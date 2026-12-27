import SwiftUI

struct MenuPopover: View {
    static let width: CGFloat = 340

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
                Text("Vigia").font(.title3.weight(.semibold))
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
                    ServiceTable {
                        ForEach(store.monitors) { monitor in serviceCells(monitor) }
                        // Só reserva a largura, para as colunas não mudarem a cada verificação.
                        stateText(words.checking).hidden()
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
        .frame(width: Self.width)
    }

    /// As quatro células de uma linha do `ServiceTable`. O texto cortado aparece inteiro ao parar o ponteiro sobre ele.
    @ViewBuilder
    private func serviceCells(_ monitor: ServiceMonitor) -> some View {
        let state = !monitor.enabled ? words.disabled : store.isBlocked(monitor) ? words.noPermission : statusTitle(monitor.status)
        let tint = color(for: monitor.status, enabled: monitor.enabled)
        let full = "\(monitor.name)\n\(monitor.targetDescription)"
        Circle().fill(tint).frame(width: 9, height: 9).accessibilityHidden(true)
        Text(monitor.name).font(.body.weight(.medium)).lineLimit(1).truncationMode(.tail).help(full)
            .accessibilityLabel("\(monitor.name), \(monitor.targetDescription), \(state)")
        // O corte no meio preserva a porta.
        Text(monitor.targetDescription).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            .lineLimit(1).truncationMode(.middle).help(full).accessibilityHidden(true)
        // Em verde a bolinha basta; o VoiceOver continua lendo o estado junto do nome.
        stateText(monitor.enabled && monitor.status == .healthy ? "" : state).foregroundStyle(tint).accessibilityHidden(true)
    }

    private func stateText(_ title: String) -> some View {
        Text(title).font(.caption.weight(.semibold)).lineLimit(1).fixedSize()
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

/// Um serviço por linha, em colunas alinhadas: bolinha, nome, endereço e estado.
/// Recebe quatro células por serviço e, no fim, uma que só define a largura mínima da coluna de estado.
/// O estado nunca é cortado. Se faltar espaço, o endereço cede até `addressFloor` e depois o nome cede.
private struct ServiceTable: Layout {
    private let gap: CGFloat = 8
    private let rowGap: CGFloat = 10
    /// Cabe um IPv4 com porta sem corte.
    private let addressFloor: CGFloat = 122

    private struct Columns {
        var dot: CGFloat = 0, name: CGFloat = 0, address: CGFloat = 0
    }

    private func rows(_ subviews: Subviews) -> [[LayoutSubview]] {
        stride(from: 0, to: subviews.count - 1, by: 4).map { Array(subviews[$0..<$0 + 4]) }
    }

    private func columns(_ subviews: Subviews, width: CGFloat) -> Columns {
        let rows = rows(subviews)
        func widest(_ column: Int) -> CGFloat { rows.map { $0[column].sizeThatFits(.unspecified).width.rounded(.up) }.max() ?? 0 }
        let state = max(widest(3), subviews.last?.sizeThatFits(.unspecified).width.rounded(.up) ?? 0)
        let dot = widest(0), name = widest(1), address = widest(2)
        let room = max(0, width - dot - state - 3 * gap)
        let addressWidth = min(address, max(room - name, addressFloor), room)
        return Columns(dot: dot, name: min(name, room - addressWidth), address: addressWidth)
    }

    private func height(of row: [LayoutSubview]) -> CGFloat {
        row.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let heights = rows(subviews).map(height)
        return CGSize(width: proposal.replacingUnspecifiedDimensions(by: CGSize(width: MenuPopover.width, height: 0)).width,
                      height: heights.reduce(0, +) + rowGap * CGFloat(max(0, heights.count - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let columns = columns(subviews, width: bounds.width)
        var y = bounds.minY
        for row in rows(subviews) {
            let height = height(of: row)
            let center = y + height / 2
            let nameX = bounds.minX + columns.dot + gap
            row[0].place(at: CGPoint(x: bounds.minX, y: center), anchor: .leading, proposal: .unspecified)
            row[1].place(at: CGPoint(x: nameX, y: center), anchor: .leading, proposal: ProposedViewSize(width: columns.name, height: height))
            row[2].place(at: CGPoint(x: nameX + columns.name + gap, y: center), anchor: .leading, proposal: ProposedViewSize(width: columns.address, height: height))
            row[3].place(at: CGPoint(x: bounds.maxX, y: center), anchor: .trailing, proposal: .unspecified)
            y += height + rowGap
        }
        subviews.last?.place(at: CGPoint(x: bounds.maxX, y: bounds.minY), anchor: .topTrailing, proposal: .unspecified)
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
    var disabled: String { english ? "Disabled" : "Desabilitado" }
    var noPermission: String { english ? "No permission" : "Sem permissão" }
    var localNetworkHint: String { english ? "Allow Vigia in System Settings › Privacy & Security › Local Network." : "Permita o Vigia em Ajustes do Sistema › Privacidade e Segurança › Rede Local." }
    func statusDescription(_ status: OverallStatus, failed: [String]) -> String {
        switch status {
        case .inactive: return english ? "Vigia: monitoring inactive" : "Vigia: monitoramento inativo"
        case .pending: return english ? "Vigia: waiting for results" : "Vigia: aguardando resultados"
        case .healthy: return english ? "Vigia: all services OK" : "Vigia: todos os serviços OK"
        case .failed: return (english ? "Vigia: issue with " : "Vigia: falha em ") + failed.joined(separator: ", ")
        }
    }
    func minutes(_ value: Int) -> String { english ? "\(value) min" : "\(value) min" }
}
