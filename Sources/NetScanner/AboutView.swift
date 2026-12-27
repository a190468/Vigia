import SwiftUI

struct AboutView: View {
    @ObservedObject var store: MonitorStore
    let onClose: () -> Void
    private var words: Words { Words(language: store.language) }

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: AppIcon.image)
                .resizable()
                .frame(width: 60, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityHidden(true)
            Text("NetScanner").font(.title2.weight(.bold)).padding(.top, 14)
            Text(words.aboutBody)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 2)

            AboutCard {
                InfoRow(label: words.appVersion, value: AppInfo.version)
                Divider()
                if let commit = AppInfo.commit {
                    InfoRow(label: "Commit", value: commit)
                    Divider()
                }
                InfoRow(label: words.system, value: words.systemRequirement(AppInfo.minimumSystem))
                Divider()
                InfoRow(label: words.license, value: "Apache 2.0")
            }
            .padding(.top, 18)

            HStack {
                Text(words.madeWith).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button(action: onClose) { Text(words.close).frame(minWidth: 60) }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.top, 18)
        }
        .padding(.horizontal, 24).padding(.top, 24).padding(.bottom, 20)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct AboutCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .padding(.horizontal, 16)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color(nsColor: .separatorColor), lineWidth: 0.5))
    }
}

private struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.semibold).textSelection(.enabled)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}

enum AppInfo {
    // `swift run` executa sem Info.plist; nesse caso valem os dados da versão mais recente.
    static let shortVersion = info("CFBundleShortVersionString") ?? Release.all[0].version
    static let version = info("CFBundleVersion").map { "\(shortVersion) (\($0))" } ?? shortVersion
    /// Incluído pelo build-app.sh; permite comparar o app com o código no GitHub.
    static let commit = info("NetScannerCommit")
    static let minimumSystem = info("LSMinimumSystemVersion") ?? "13.0"

    private static func info(_ key: String) -> String? { Bundle.main.object(forInfoDictionaryKey: key) as? String }
}

extension Words {
    var aboutTitle: String { english ? "About NetScanner" : "Sobre o NetScanner" }
}

private extension Words {
    var aboutBody: String { english ? "Monitors local network services from the menu bar" : "Monitora os serviços da rede local pela barra de menus" }
    var appVersion: String { english ? "App version" : "Versão do app" }
    var system: String { english ? "System" : "Sistema" }
    var license: String { english ? "License" : "Licença" }
    var madeWith: String { english ? "Made with Swift" : "Feito com Swift" }
    var close: String { english ? "Close" : "Fechar" }
    func systemRequirement(_ version: String) -> String { english ? "macOS \(version) or later" : "macOS \(version) ou posterior" }
}
