import SwiftUI

struct MenuPopover: View {
    @ObservedObject var store: MonitorStore
    let onOpenSettings: () -> Void
    @State private var showingNews = false
    @State private var showingAbout = false

    private var words: Words { Words(language: store.language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(nsImage: AppIcon.image).resizable().frame(width: 30, height: 30).clipShape(RoundedRectangle(cornerRadius: 7))
                Text("NetScanner").font(.title3.weight(.semibold))
                Spacer()
                Circle().fill(Color(nsColor: store.overallColor)).frame(width: 10, height: 10)
            }
            .padding(.bottom, 12)

            Divider()
            Toggle(words.monitoring, isOn: $store.monitoringEnabled)
                .toggleStyle(.switch)
                .padding(.vertical, 10)
            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text(words.protectionStatus).font(.headline)
                if store.monitors.isEmpty {
                    Text(words.noServices).font(.subheadline).foregroundStyle(.secondary).padding(.vertical, 6)
                } else {
                    ForEach(store.monitors) { monitor in
                        HStack(spacing: 9) {
                            Circle().fill(color(for: monitor.status, enabled: monitor.enabled)).frame(width: 9, height: 9)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(monitor.name).font(.body.weight(.medium))
                                Text(monitor.targetDescription).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 4)
                            Text(statusTitle(monitor.status)).font(.caption.weight(.semibold)).foregroundStyle(color(for: monitor.status, enabled: monitor.enabled))
                        }
                        .padding(.vertical, 3)
                    }
                }
            }
            .padding(.vertical, 10)

            Divider()
            Button { showingNews = true } label: { menuRow(words.news, icon: "sparkles") }
            Divider()
            Button(action: onOpenSettings) { menuRow(words.settings, icon: "gearshape") }
            Divider()
            Button { showingAbout = true } label: { menuRow(words.about, icon: "info.circle") }
            Button { NSApp.terminate(nil) } label: { menuRow(words.quit, icon: "power") }
        }
        .buttonStyle(.plain)
        .padding(14)
        .frame(width: 300)
        .sheet(isPresented: $showingNews) { InfoSheet(title: words.news, bodyText: words.newsBody) }
        .sheet(isPresented: $showingAbout) { InfoSheet(title: words.about, bodyText: "NetScanner\n\(words.aboutBody)") }
    }

    private func menuRow(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 6).contentShape(Rectangle())
    }
    private func color(for status: CheckStatus, enabled: Bool) -> Color {
        guard enabled else { return .gray }
        switch status { case .healthy: return .green; case .failed: return .red; case .checking: return .blue; case .unknown: return .gray }
    }
    private func statusTitle(_ status: CheckStatus) -> String {
        switch status { case .healthy: return words.ok; case .failed: return words.failed; case .checking: return words.checking; case .unknown: return words.waiting }
    }
}

struct InfoSheet: View {
    let title: String
    let bodyText: String
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 16) {
            Text(title).font(.title2.weight(.semibold))
            Text(bodyText).multilineTextAlignment(.center).foregroundStyle(.secondary)
            Button("OK") { dismiss() }.keyboardShortcut(.defaultAction)
        }
        .padding(28).frame(minWidth: 340, minHeight: 160)
    }
}

struct Words {
    let language: String
    var english: Bool { language == "en" }
    var monitoring: String { english ? "Monitoring" : "Monitorar" }
    var protectionStatus: String { english ? "Protection status" : "Status da proteção" }
    var noServices: String { english ? "No services configured." : "Nenhum serviço cadastrado." }
    var interval: String { english ? "Check interval" : "Intervalo" }
    var news: String { english ? "What's New…" : "Novidades…" }
    var settings: String { english ? "Settings…" : "Ajustes…" }
    var about: String { english ? "About" : "Sobre" }
    var quit: String { english ? "Quit" : "Sair" }
    var ok: String { "OK" }
    var failed: String { english ? "Issue" : "Falha" }
    var checking: String { english ? "Checking" : "Verificando" }
    var waiting: String { english ? "Waiting" : "Aguardando" }
    var newsBody: String { english ? "The first NetScanner build is ready for network monitoring." : "A primeira versão do NetScanner está pronta para monitoramento de rede." }
    var aboutBody: String { english ? "A menu bar utility for monitoring local network services." : "Utilitário da barra de menus para monitorar serviços da rede local." }
    func statusDescription(_ status: OverallStatus, failed: [String]) -> String {
        switch status {
        case .inactive: return english ? "NetScanner: monitoring inactive" : "NetScanner: monitoramento inativo"
        case .pending: return english ? "NetScanner: waiting for results" : "NetScanner: aguardando resultados"
        case .healthy: return english ? "NetScanner: all services OK" : "NetScanner: todos os serviços OK"
        case .failed: return (english ? "NetScanner: issue with " : "NetScanner: falha em ") + failed.joined(separator: ", ")
        }
    }
    func minutes(_ value: Int) -> String { english ? "\(value) min" : "\(value) min" }
}
