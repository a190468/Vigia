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
                InfoRow(label: words.system, value: words.systemRequirement(AppInfo.minimumSystem))
                Divider()
                InfoRow(label: words.license, value: "Apache 2.0")
            }
            .padding(.top, 18)

            Text(words.whatsNew)
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 4).padding(.top, 18).padding(.bottom, 8)

            AboutCard {
                ForEach(Array(Release.recent.enumerated()), id: \.element.id) { index, release in
                    if index > 0 { Divider() }
                    ReleaseRow(release: release, isCurrent: release.version == AppInfo.shortVersion, words: words)
                }
            }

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

private struct ReleaseRow: View {
    let release: Release
    let isCurrent: Bool
    let words: Words

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(release.version)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(isCurrent ? Color.white : Color.accentColor)
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(isCurrent ? Color.accentColor : Color.accentColor.opacity(0.12), in: Capsule())
                Text(words.english ? release.title.en : release.title.pt).fontWeight(.semibold)
                if isCurrent { Text(words.thisVersion).font(.caption).foregroundStyle(.secondary) }
                Spacer(minLength: 4)
                Text(words.shortDate(release.date)).font(.caption).foregroundStyle(.secondary)
            }
            ForEach(words.english ? release.changes.en : release.changes.pt, id: \.self) { change in
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text("•").foregroundStyle(.secondary).accessibilityHidden(true)
                    Text(change).fixedSize(horizontal: false, vertical: true)
                }
                .font(.callout)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
    }
}

enum AppInfo {
    // `swift run` executa sem Info.plist; nesse caso valem os dados da versão mais recente.
    static let shortVersion = info("CFBundleShortVersionString") ?? Release.all[0].version
    static let version = info("CFBundleVersion").map { "\(shortVersion) (\($0))" } ?? shortVersion
    static let minimumSystem = info("LSMinimumSystemVersion") ?? "13.0"

    private static func info(_ key: String) -> String? { Bundle.main.object(forInfoDictionaryKey: key) as? String }
}

/// Novidades de cada versão, da mais nova para a mais antiga.
/// Ao mudar `CFBundleShortVersionString` no AppInfo.plist, inclua a versão aqui.
struct Release: Identifiable {
    let version: String
    let date: DateComponents
    let title: (pt: String, en: String)
    let changes: (pt: [String], en: [String])
    var id: String { version }

    static var recent: ArraySlice<Release> { all.prefix(3) }

    static let all = [
        Release(
            version: "0.2.0",
            date: DateComponents(year: 2026, month: 12, day: 26),
            title: ("Ajustes em duas colunas", "Two-column settings"),
            changes: (
                ["Serviços à esquerda e edição à direita, na mesma janela.",
                 "Aviso no serviço em falha, com botão para verificar na hora.",
                 "Esta janela mostra a versão do app e o que mudou."],
                ["Services on the left and editing on the right, in the same window.",
                 "Failing services show an alert with a button to check right away.",
                 "This window shows the app version and what changed."]
            )
        ),
        Release(
            version: "0.1.0",
            date: DateComponents(year: 2026, month: 12, day: 26),
            title: ("Primeira versão", "First version"),
            changes: (
                ["Monitoramento por ping, porta TCP e serviço Bonjour.",
                 "Ícone na barra de menus indica se está tudo OK ou se há falha."],
                ["Monitoring by ping, TCP port and Bonjour service.",
                 "Menu bar icon shows whether everything is OK or something failed."]
            )
        )
    ]
}

extension Words {
    var aboutTitle: String { english ? "About NetScanner" : "Sobre o NetScanner" }
}

private extension Words {
    var aboutBody: String { english ? "Monitors local network services from the menu bar" : "Monitora os serviços da rede local pela barra de menus" }
    var appVersion: String { english ? "App version" : "Versão do app" }
    var system: String { english ? "System" : "Sistema" }
    var license: String { english ? "License" : "Licença" }
    var whatsNew: String { english ? "What's new" : "Novidades" }
    var thisVersion: String { english ? "this version" : "esta versão" }
    var madeWith: String { english ? "Made with Swift" : "Feito com Swift" }
    var close: String { english ? "Close" : "Fechar" }
    func systemRequirement(_ version: String) -> String { english ? "macOS \(version) or later" : "macOS \(version) ou posterior" }
    func shortDate(_ components: DateComponents) -> String {
        guard let date = Calendar(identifier: .gregorian).date(from: components) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: english ? "en_US" : "pt_BR")
        formatter.setLocalizedDateFormatFromTemplate("ddMM")
        return formatter.string(from: date)
    }
}
