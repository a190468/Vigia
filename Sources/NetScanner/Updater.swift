import Foundation
import SwiftUI

/// De onde vêm as atualizações: o `atualizar.sh` incluído no app, que usa o git e o acesso ao GitHub desta máquina.
/// Para distribuir versões prontas a outras pessoas, basta trocar este tipo.
struct UpdateSource: Sendable {
    let script: URL
    let applications: URL

    /// Nulo fora de uma pasta Aplicativos: cópias de desenvolvimento não verificam nem se substituem.
    static func installed(in bundle: Bundle = .main) -> UpdateSource? {
        let folder = bundle.bundleURL.deletingLastPathComponent()
        guard AppInfo.commit != nil, folder.lastPathComponent == "Applications",
              let script = bundle.url(forResource: "atualizar", withExtension: "sh") else { return nil }
        return UpdateSource(script: script, applications: folder)
    }

    /// Commit mais novo, ou nulo se o instalado já é o mais novo.
    func newerVersion() async throws -> String? {
        let source = self
        return try await Task.detached(priority: .utility) {
            let output = Pipe()
            let process = source.process(["--verificar"], output: output, errors: FileHandle.nullDevice)
            try process.run()
            let data = output.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { throw Failure() }
            let commit = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            return commit.isEmpty ? nil : commit
        }.value
    }

    /// Instala a versão mais nova. No sucesso o script fecha e reabre o app, então normalmente não retorna.
    func install() async throws {
        let source = self
        try await Task.detached(priority: .userInitiated) {
            // Arquivo em vez de pipe: o script continua escrevendo depois que o app fecha.
            let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/Vigia-atualizacao.log")
            try Data().write(to: url)
            let log = try FileHandle(forWritingTo: url)
            defer { try? log.close() }
            let process = source.process([], output: log, errors: log)
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { throw Failure() }
        }.value
    }

    /// Até a 0.2.0 o app se chamava NetScanner, e o script daquela versão ainda instala com esse nome de arquivo.
    /// Aqui o app se renomeia: no sucesso, o script o fecha e abre o Vigia.app. Se falhar, segue com o nome antigo.
    func finishRename(from bundle: Bundle = .main) {
        guard bundle.bundleURL.lastPathComponent == "NetScanner.app" else { return }
        let process = process(["--renomear"], output: FileHandle.nullDevice, errors: FileHandle.nullDevice)
        guard (try? process.run()) != nil else { return }
        process.waitUntilExit()
    }

    private struct Failure: Error {}

    private func process(_ arguments: [String], output: Any, errors: Any) -> Process {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [script.path] + arguments
        process.environment = ProcessInfo.processInfo.environment.merging(["VIGIA_DEST": applications.path]) { $1 }
        process.currentDirectoryURL = URL(fileURLWithPath: "/")
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = errors
        return process
    }
}

@MainActor
final class Updater: ObservableObject {
    enum State: Equatable {
        case idle
        case available(String)
        case installing
        case failed
    }

    @Published private(set) var state: State
    private let source: UpdateSource?
    private var isChecking = false
    private var hasChecked = false

    init(source: UpdateSource? = .installed(), state: State = .idle) {
        self.source = source
        self.state = state
    }

    /// Verifica uma vez por execução, em segundo plano. Sem internet, não avisa nada e fica para a próxima chamada.
    func checkIfNeeded() {
        guard let source, !hasChecked, !isChecking else { return }
        isChecking = true
        Task {
            defer { isChecking = false }
            do {
                let newer = try await source.newerVersion()
                hasChecked = true
                if let newer { state = .available(newer) }
            } catch {}
        }
    }

    func install() {
        guard let source, state != .installing else { return }
        state = .installing
        Task {
            do {
                try await source.install()
                // Só chega aqui se não havia nada para instalar.
                state = .idle
            } catch {
                state = .failed
            }
        }
    }
}

/// Faixa do pop-up. Não ocupa espaço quando não há atualização.
struct UpdateBanner: View {
    @ObservedObject var updater: Updater
    let words: Words

    var body: some View {
        switch updater.state {
        case .idle:
            EmptyView()
        case .available(let commit):
            row(words.updateAvailable, detail: "Commit \(commit)") {
                Button(words.updateNow) { updater.install() }
            }
        case .installing:
            row(words.updating, detail: words.updatingDetail) { ProgressView().controlSize(.small) }
        case .failed:
            row(words.updateFailed, detail: words.updateFailedDetail) {
                Button(words.tryAgain) { updater.install() }
            }
        }
    }

    private func row<Accessory: View>(_ title: String, detail: String, @ViewBuilder accessory: () -> Accessory) -> some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold))
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                accessory().buttonStyle(.bordered).controlSize(.small)
            }
            .padding(.vertical, 10)
        }
    }
}

private extension Words {
    var updateAvailable: String { english ? "New version available" : "Nova versão disponível" }
    var updateNow: String { english ? "Update" : "Atualizar" }
    var updating: String { english ? "Updating…" : "Atualizando…" }
    var updatingDetail: String { english ? "Vigia will reopen when it's done." : "O Vigia reabre ao terminar." }
    var updateFailed: String { english ? "Couldn't update" : "Não foi possível atualizar" }
    var updateFailedDetail: String { english ? "The current version is still working." : "A versão atual continua funcionando." }
    var tryAgain: String { english ? "Try Again" : "Tentar de novo" }
}
