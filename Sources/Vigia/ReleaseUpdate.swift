import AppKit
import CryptoKit
import Foundation
import Security

/// Atualização do app distribuído em DMG: procura a versão mais nova nas Releases públicas do GitHub.
/// O `empacotar.sh` grava o endereço em `VigiaUpdateFeed`. O app compilado no próprio Mac não tem essa chave
/// e continua usando o `atualizar.sh`.
struct ReleaseUpdate: UpdateSource {
    let feed: URL
    let app: URL
    let identifier: String
    let version: String
    var downloadPage: URL? { URL(string: "https://github.com/a190468/Vigia/releases/latest") }

    /// Nulo fora de uma pasta Aplicativos: aberto direto do DMG, o app não verifica nem se substitui.
    static func installed(in bundle: Bundle = .main) -> ReleaseUpdate? {
        guard bundle.bundleURL.deletingLastPathComponent().lastPathComponent == "Applications",
              let feed = (bundle.object(forInfoDictionaryKey: "VigiaUpdateFeed") as? String).flatMap(URL.init(string:)),
              let identifier = bundle.bundleIdentifier,
              let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else { return nil }
        return ReleaseUpdate(feed: feed, app: bundle.bundleURL, identifier: identifier, version: version)
    }

    func newerVersion() async throws -> NewVersion? {
        try await newerRelease().map { .release($0.version) }
    }

    /// Baixa, confere e troca o app. No sucesso, encerra este processo e abre a versão nova.
    func install() async throws {
        guard let release = try await newerRelease() else { return }
        guard let asset = release.assets.first(where: { $0.name.hasSuffix(".dmg") }),
              let digest = asset.digest, digest.hasPrefix("sha256:") else { throw Failure.incompleteRelease }

        let (download, response) = try await URLSession.shared.download(from: asset.url)
        defer { try? FileManager.default.removeItem(at: download) }
        try Self.checkStatus(response)

        let source = self
        try await Task.detached(priority: .userInitiated) {
            guard try Self.sha256(of: download) == digest.dropFirst("sha256:".count).lowercased() else { throw Failure.wrongDigest }
            try source.replaceApp(with: download, version: release.version)
        }.value
        try relaunch()
        await NSApp.terminate(nil)
    }

    enum Failure: Error { case badResponse, incompleteRelease, wrongDigest, command, wrongApp, invalidSignature }

    // MARK: - Release

    struct Release: Decodable {
        struct Asset: Decodable {
            let name: String
            let url: URL
            /// "sha256:…", calculado pelo GitHub ao receber o arquivo.
            let digest: String?
            enum CodingKeys: String, CodingKey { case name, digest, url = "browser_download_url" }
        }
        let tag: String
        let assets: [Asset]
        var version: String { tag.hasPrefix("v") ? String(tag.dropFirst()) : tag }
        enum CodingKeys: String, CodingKey { case tag = "tag_name", assets }
    }

    private func newerRelease() async throws -> Release? {
        var request = URLRequest(url: feed, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.checkStatus(response)
        let release = try JSONDecoder().decode(Release.self, from: data)
        return Self.isVersion(release.version, newerThan: version) ? release : nil
    }

    static func isVersion(_ candidate: String, newerThan current: String) -> Bool {
        candidate.compare(current, options: .numeric) == .orderedDescending
    }

    private static func checkStatus(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { return }
        guard http.statusCode == 200 else { throw Failure.badResponse }
    }

    private static func sha256(of file: URL) throws -> String {
        SHA256.hash(data: try Data(contentsOf: file, options: .mappedIfSafe)).map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Troca

    private var replaced: URL { app.appendingPathExtension("antigo") }

    private func replaceApp(with image: URL, version: String) throws {
        let files = FileManager.default
        let mount = files.temporaryDirectory.appendingPathComponent("Vigia-\(UUID().uuidString)")
        // Na mesma pasta do app, para que a troca seja só mudar nomes.
        let new = app.appendingPathExtension("novo")
        try files.createDirectory(at: mount, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: mount) }

        try? files.removeItem(at: new)
        try run("/usr/bin/hdiutil", ["attach", image.path, "-nobrowse", "-readonly", "-noautoopen", "-mountpoint", mount.path])
        do {
            defer { try? run("/usr/bin/hdiutil", ["detach", mount.path, "-force"]) }
            try files.copyItem(at: mount.appendingPathComponent("Vigia.app"), to: new)
        }

        do {
            try verify(new, version: version)
            try? files.removeItem(at: replaced)
            try files.moveItem(at: app, to: replaced)
            do { try files.moveItem(at: new, to: app) } catch {
                try? files.moveItem(at: replaced, to: app)
                throw error
            }
        } catch {
            try? files.removeItem(at: new)
            throw error
        }
    }

    /// A assinatura precisa estar íntegra e o app precisa ser o Vigia da versão anunciada.
    /// Se este app foi assinado com um certificado, o novo tem de atender à mesma identidade.
    private func verify(_ new: URL, version: String) throws {
        guard let info = NSDictionary(contentsOf: new.appendingPathComponent("Contents/Info.plist")),
              info["CFBundleIdentifier"] as? String == identifier,
              info["CFBundleShortVersionString"] as? String == version else { throw Failure.wrongApp }
        var code: SecStaticCode?
        guard SecStaticCodeCreateWithPath(new as CFURL, [], &code) == errSecSuccess, let code else { throw Failure.invalidSignature }
        let flags = SecCSFlags(rawValue: kSecCSStrictValidate | kSecCSCheckAllArchitectures | kSecCSCheckNestedCode)
        guard SecStaticCodeCheckValidity(code, flags, try requiredIdentity()) == errSecSuccess else { throw Failure.invalidSignature }
    }

    /// Nulo quando este app tem só assinatura local (ad hoc), que não identifica o autor.
    private func requiredIdentity() throws -> SecRequirement? {
        var current: SecCode?
        guard SecCodeCopySelf([], &current) == errSecSuccess, let current else { throw Failure.invalidSignature }
        var file: SecStaticCode?
        guard SecCodeCopyStaticCode(current, [], &file) == errSecSuccess, let file else { throw Failure.invalidSignature }
        var info: CFDictionary?
        guard SecCodeCopySigningInformation(file, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let info = info as? [String: Any] else { throw Failure.invalidSignature }
        guard let certificates = info[kSecCodeInfoCertificates as String] as? [Any], !certificates.isEmpty else { return nil }
        var requirement: SecRequirement?
        guard SecCodeCopyDesignatedRequirement(file, [], &requirement) == errSecSuccess, let requirement else { throw Failure.invalidSignature }
        return requirement
    }

    /// Espera este processo terminar, apaga a versão anterior e abre a nova.
    private func relaunch() throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; rm -rf \"$3\"; open \"$2\"",
                             "vigia", String(ProcessInfo.processInfo.processIdentifier), app.path, replaced.path]
        process.currentDirectoryURL = URL(fileURLWithPath: "/")
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
    }

    private func run(_ tool: String, _ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw Failure.command }
    }
}
