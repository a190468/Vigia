import SwiftUI

struct MenuPopover: View {
    @ObservedObject var store: MonitorStore
    @ObservedObject var updater: Updater
    let onOpenNews: () -> Void
    let onOpenSettings: () -> Void
    let onOpenFeedback: () -> Void
    let onOpenAbout: () -> Void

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

            UpdateBanner(updater: updater, words: words)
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
                            Text(store.isBlocked(monitor) ? words.noPermission : statusTitle(monitor.status)).font(.caption.weight(.semibold)).foregroundStyle(color(for: monitor.status, enabled: monitor.enabled))
                        }
                        .padding(.vertical, 3)
                    }
                    if store.monitors.contains(where: store.isBlocked) {
                        Text(words.localNetworkHint).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.vertical, 10)

            Divider()
            Button(action: onOpenNews) { menuRow(words.news, icon: "sparkles") }
            Divider()
            Button(action: onOpenSettings) { menuRow(words.settings, icon: "gearshape") }
            Divider()
            Button(action: onOpenFeedback) { menuRow(words.feedback, icon: "ladybug") }
            Button(action: onOpenAbout) { menuRow(words.about, icon: "info.circle") }
            Button { NSApp.terminate(nil) } label: { menuRow(words.quit, icon: "power") }
        }
        .buttonStyle(.plain)
        .padding(14)
        .frame(width: 300)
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

struct Words {
    let language: String
    var english: Bool { language == "en" }
    var monitoring: String { english ? "Monitoring" : "Monitorar" }
    var protectionStatus: String { english ? "Protection status" : "Status da proteção" }
    var noServices: String { english ? "No services configured." : "Nenhum serviço cadastrado." }
    var interval: String { english ? "Check every" : "Verificar a cada" }
    var news: String { english ? "What's New…" : "Novidades…" }
    var settings: String { english ? "Settings…" : "Ajustes…" }
    var feedback: String { english ? "Problem or Suggestion…" : "Problema ou sugestão…" }
    var about: String { english ? "About" : "Sobre" }
    var quit: String { english ? "Quit" : "Sair" }
    var ok: String { "OK" }
    var failed: String { english ? "Issue" : "Falha" }
    var checking: String { english ? "Checking" : "Verificando" }
    var waiting: String { english ? "Waiting" : "Aguardando" }
    var noPermission: String { english ? "No permission" : "Sem permissão" }
    var localNetworkHint: String { english ? "Allow NetScanner in System Settings › Privacy & Security › Local Network." : "Permita o NetScanner em Ajustes do Sistema › Privacidade e Segurança › Rede Local." }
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
