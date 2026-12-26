import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: MonitorStore
    @ObservedObject var model: SettingsModel
    private var words: Words { Words(language: store.language) }

    var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar(store: store, model: model)
                .frame(width: 236)
                .background(SidebarBackground().ignoresSafeArea())
            Divider().ignoresSafeArea()
            detail
                .padding(.horizontal, 28)
                .padding(.top, 8)
                .padding(.bottom, 20)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .alert(unsavedTitle, isPresented: isPresented($model.pendingSelection), presenting: model.pendingSelection) { target in
            Button(words.save) { model.saveAndSelect(target) }
            Button(words.discard, role: .destructive) { model.discardAndSelect(target) }
            Button(words.keepEditing, role: .cancel) {}
        } message: { _ in Text(words.unsavedMessage) }
    }

    @ViewBuilder private var detail: some View {
        if model.selection == .general {
            GeneralPane(store: store)
        } else {
            ServicePane(store: store, model: model)
        }
    }

    private var unsavedTitle: String {
        model.selectedMonitor.map { words.unsavedTitle($0.name) } ?? words.unsavedNewTitle
    }
}

// MARK: - Coluna esquerda

private struct SettingsSidebar: View {
    @ObservedObject var store: MonitorStore
    @ObservedObject var model: SettingsModel
    private var words: Words { Words(language: store.language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SidebarRow(title: words.general, isSelected: model.selection == .general) {
                Image(systemName: "slider.horizontal.3").foregroundStyle(.secondary)
            } action: { model.select(.general) }

            Text(words.services)
                .font(.callout.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 10).padding(.top, 14).padding(.bottom, 6)

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(store.monitors) { monitor in
                            let selection = SettingsSelection.service(monitor.id)
                            SidebarRow(title: monitor.name, subtitle: monitor.targetDescription, isSelected: model.selection == selection) {
                                StatusSymbol(status: monitor.status, enabled: monitor.enabled, words: words)
                            } action: { model.select(selection) }
                            .id(selection)
                        }
                        if store.monitors.isEmpty || model.selection == .newService {
                            SidebarRow(title: words.newService, subtitle: words.notSavedYet, isSelected: model.selection == .newService) {
                                Image(systemName: "minus.circle").foregroundStyle(.secondary)
                            } action: { model.select(.newService) }
                            .id(SettingsSelection.newService)
                        }
                    }
                }
                .onChange(of: model.selection) { selection in proxy.scrollTo(selection) }
                // Ao adicionar um serviço a seleção não muda, mas a linha do rascunho desce.
                .onChange(of: store.monitors.count) { _ in proxy.scrollTo(model.selection) }
            }

            Divider()
            HStack {
                Text(words.monitoring).fontWeight(.medium)
                Spacer()
                Toggle(words.monitoring, isOn: $store.monitoringEnabled).labelsHidden().toggleStyle(.switch).controlSize(.small)
            }
            .padding(.horizontal, 10).padding(.top, 10).padding(.bottom, 2)
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }
}

private struct SidebarRow<Icon: View>: View {
    let title: String
    var subtitle: String?
    let isSelected: Bool
    @ViewBuilder let icon: Icon
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                icon.font(.system(size: 16)).frame(width: 18)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).fontWeight(.medium)
                    if let subtitle { Text(subtitle).font(.callout).foregroundStyle(.secondary) }
                }
                .lineLimit(1)
                .truncationMode(.middle)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(minHeight: subtitle == nil ? 34 : 46)
            .background(isSelected ? Color.accentColor.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 8))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Estado por forma e cor, para não depender só da cor.
private struct StatusSymbol: View {
    let status: CheckStatus
    let enabled: Bool
    let words: Words

    var body: some View {
        symbol.help(title).accessibilityLabel(title)
    }

    @ViewBuilder private var symbol: some View {
        if !enabled {
            Image(systemName: "minus.circle").foregroundStyle(.secondary)
        } else {
            switch status {
            case .healthy: Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, .green)
            case .failed: Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.white, .red)
            case .checking: Image(systemName: "arrow.triangle.2.circlepath.circle.fill").foregroundStyle(.white, .blue)
            case .unknown: Image(systemName: "minus.circle").foregroundStyle(.secondary)
            }
        }
    }

    private var title: String {
        guard enabled else { return words.disabled }
        switch status {
        case .healthy: return words.ok
        case .failed: return words.failed
        case .checking: return words.checking
        case .unknown: return words.waiting
        }
    }
}

private struct SidebarBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .sidebar
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

// MARK: - Painel direito

private struct GeneralPane: View {
    @ObservedObject var store: MonitorStore
    private var words: Words { Words(language: store.language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PaneTitle(text: words.general)
            VStack(alignment: .leading, spacing: 14) {
                FormRow(label: words.interval) {
                    Picker(words.interval, selection: $store.intervalMinutes) {
                        ForEach([1, 5, 10, 15, 30, 60], id: \.self) { value in Text(words.minutes(value)).tag(value) }
                    }
                    .labelsHidden().frame(width: 110)
                }
                FormRow(label: words.languageLabel) {
                    Picker(words.languageLabel, selection: $store.language) {
                        Text("Português (Brasil)").tag("pt-BR")
                        Text("English").tag("en")
                    }
                    .labelsHidden().frame(width: 180)
                }
            }
        }
    }
}

private struct ServicePane: View {
    @ObservedObject var store: MonitorStore
    @ObservedObject var model: SettingsModel
    @State private var removalCandidate: ServiceMonitor?
    @FocusState private var isNameFocused: Bool
    private var words: Words { Words(language: store.language) }
    private var isFirstService: Bool { store.monitors.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header.padding(.bottom, 22)
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if let monitor = model.selectedMonitor, store.isFailing(monitor) {
                        FailureBanner(monitor: monitor, words: words) { store.check(monitor) }
                    }
                    form
                }
                // Espaço para o anel de foco dos campos, que a rolagem cortaria.
                .padding(4)
            }
            .padding(-4)
            footer
        }
        // Depois de adicionar um serviço, o cursor volta ao Nome para cadastrar o próximo.
        .onChange(of: store.monitors.count) { _ in
            if model.selection == .newService { isNameFocused = true }
        }
        .alert(words.removeTitle(removalCandidate?.name ?? ""), isPresented: isPresented($removalCandidate), presenting: removalCandidate) { monitor in
            Button(words.remove, role: .destructive) { model.remove(monitor) }
            Button(words.cancel, role: .cancel) {}
        } message: { _ in Text(words.removeMessage) }
    }

    @ViewBuilder private var header: some View {
        if let monitor = model.selectedMonitor {
            HStack(spacing: 12) {
                PaneTitle(text: monitor.name)
                Spacer()
                Button { model.select(.newService) } label: { Label(words.add, systemImage: "plus") }.fixedSize()
            }
        } else {
            VStack(alignment: .leading, spacing: 6) {
                PaneTitle(text: isFirstService ? words.firstServiceTitle : words.newService)
                Text(words.newServiceHint).foregroundStyle(.secondary)
            }
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 14) {
            FormRow(label: words.name) {
                TextField(words.name, text: $model.draft.name, prompt: Text(words.nameExample))
                    .focused($isNameFocused)
            }
            FormRow(label: words.checkType) {
                Picker(words.checkType, selection: $model.draft.kind) {
                    Text(words.ping).tag(CheckKind.ping)
                    Text(words.tcp).tag(CheckKind.tcp)
                    Text(words.bonjour).tag(CheckKind.bonjour)
                }
                .pickerStyle(.segmented)
            }
            if model.draft.kind == .bonjour {
                FormRow(label: words.bonjourType) {
                    TextField(words.bonjourType, text: $model.draft.serviceType, prompt: Text(verbatim: "_ipp._tcp"))
                }
                FormRow(label: "") {
                    Text(words.exampleTypes).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            } else {
                FormRow(label: words.host) {
                    TextField(words.host, text: $model.draft.host, prompt: Text(words.hostExample))
                }
            }
            if model.draft.kind == .tcp {
                FormRow(label: words.port) {
                    TextField(words.port, text: $model.draft.port, prompt: Text(verbatim: "443")).frame(width: 96)
                }
            }
            FormRow(label: words.enabled) {
                Toggle(words.enabled, isOn: $model.draft.enabled).toggleStyle(.switch).controlSize(.small)
            }
            if let problem = model.problem {
                FormRow(label: "") {
                    Label(words.message(for: problem), systemImage: "exclamationmark.circle").foregroundStyle(.red)
                }
            }
        }
        .labelsHidden()
        .textFieldStyle(.roundedBorder)
    }

    private var footer: some View {
        VStack(spacing: 16) {
            Divider()
            HStack(spacing: 8) {
                if let monitor = model.selectedMonitor {
                    Button(role: .destructive) { removalCandidate = monitor } label: {
                        Label(words.removeService, systemImage: "trash").foregroundStyle(.red)
                    }
                    .buttonStyle(.borderless)
                }
                Spacer()
                if !isFirstService {
                    Button(words.cancel) { model.cancel() }
                        .keyboardShortcut(.cancelAction)
                        .disabled(model.selectedMonitor != nil && !model.hasChanges)
                }
                Button(words.save) { model.save() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                    .disabled(model.selectedMonitor != nil && !model.hasChanges)
            }
        }
        .padding(.top, 12)
    }
}

private struct FailureBanner: View {
    let monitor: ServiceMonitor
    let words: Words
    let onCheck: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill").font(.title2).foregroundStyle(.white, .red).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(monitor.kind == .bonjour ? words.notFound(monitor.targetDescription) : words.noResponse(monitor.targetDescription))
                    .fontWeight(.semibold)
                    .fixedSize(horizontal: false, vertical: true)
                if let lastChecked = monitor.lastChecked {
                    TimelineView(.periodic(from: .now, by: 15)) { context in
                        Text(words.checkedAgo(seconds: context.date.timeIntervalSince(lastChecked)))
                            .font(.callout).foregroundStyle(.secondary)
                    }
                }
            }
            Spacer(minLength: 0)
            Button(monitor.status == .checking ? words.checkingNow : words.checkNow, action: onCheck)
                .disabled(monitor.status == .checking)
                .fixedSize()
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct PaneTitle: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 22, weight: .semibold)).lineLimit(1).truncationMode(.tail).accessibilityAddTraits(.isHeader)
    }
}

private struct FormRow<Content: View>: View {
    let label: String
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 14) {
            Text(label).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
                .frame(width: 116, alignment: .trailing)
                .accessibilityHidden(true)
            content.frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 28)
    }
}

private func isPresented<Value>(_ item: Binding<Value?>) -> Binding<Bool> {
    Binding(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })
}

private extension Words {
    var general: String { english ? "General" : "Geral" }
    var services: String { english ? "Services" : "Serviços" }
    var newService: String { english ? "New service" : "Novo serviço" }
    var notSavedYet: String { english ? "Not saved yet" : "Ainda não salvo" }
    var firstServiceTitle: String { english ? "Add your first service" : "Cadastre o primeiro serviço" }
    var newServiceHint: String { english ? "Choose what to check. The result appears in the menu bar." : "Escolha o que verificar. O resultado aparece na barra de menus." }
    var add: String { english ? "Add service" : "Adicionar serviço" }
    var enabled: String { english ? "Enabled" : "Habilitado" }
    var disabled: String { english ? "Disabled" : "Desabilitado" }
    var languageLabel: String { english ? "Language" : "Idioma" }
    var name: String { english ? "Name" : "Nome" }
    var nameExample: String { english ? "E.g. Router" : "Ex.: Roteador" }
    var checkType: String { english ? "Check type" : "Tipo de validação" }
    var port: String { english ? "Port" : "Porta" }
    var bonjourType: String { english ? "Bonjour service type" : "Tipo de serviço Bonjour" }
    var cancel: String { english ? "Cancel" : "Cancelar" }
    var save: String { english ? "Save" : "Salvar" }
    var ping: String { "IP / Ping" }
    var tcp: String { english ? "TCP port" : "Porta TCP" }
    var bonjour: String { english ? "Bonjour service" : "Serviço Bonjour" }
    var host: String { "IP / Host" }
    var hostExample: String { english ? "E.g. 192.168.1.1" : "Ex.: 192.168.1.1" }
    var exampleTypes: String { english ? "Examples: _ipp._tcp, _airplay._tcp, _googlecast._tcp, _smb._tcp, _ssh._tcp, _http._tcp, _hap._tcp, _matter._tcp" : "Ex.: _ipp._tcp, _airplay._tcp, _googlecast._tcp, _smb._tcp, _ssh._tcp, _http._tcp, _hap._tcp, _matter._tcp" }

    func message(for problem: ServiceDraft.Problem) -> String {
        switch problem {
        case .missingName: return english ? "Enter a name." : "Informe um nome."
        case .missingHost: return english ? "Enter an IP address or host." : "Informe um IP ou host."
        case .invalidPort: return english ? "Port must be between 1 and 65535." : "A porta precisa estar entre 1 e 65535."
        }
    }

    func noResponse(_ target: String) -> String { english ? "No response from \(target)" : "Sem resposta em \(target)" }
    func notFound(_ type: String) -> String { english ? "No \(type) service found on the network" : "Nenhum serviço \(type) encontrado na rede" }
    var checkNow: String { english ? "Check now" : "Verificar agora" }
    var checkingNow: String { english ? "Checking…" : "Verificando…" }
    func checkedAgo(seconds: TimeInterval) -> String {
        let minutes = Int(seconds / 60)
        if minutes < 1 { return english ? "Checked just now" : "Verificado há menos de 1 min" }
        let amount: String
        switch minutes {
        case ..<60: amount = "\(minutes) min"
        case ..<1440: amount = "\(minutes / 60) h"
        default:
            let days = minutes / 1440
            amount = english ? "\(days) day\(days == 1 ? "" : "s")" : "\(days) dia\(days == 1 ? "" : "s")"
        }
        return english ? "Checked \(amount) ago" : "Verificado há \(amount)"
    }

    var removeService: String { english ? "Remove service" : "Remover serviço" }
    var remove: String { english ? "Remove" : "Remover" }
    func removeTitle(_ name: String) -> String { english ? "Remove “\(name)”?" : "Remover “\(name)”?" }
    var removeMessage: String { english ? "The service will no longer be monitored. This can't be undone." : "O serviço deixa de ser monitorado. Não é possível desfazer." }

    func unsavedTitle(_ name: String) -> String { english ? "Save changes to “\(name)”?" : "Salvar as alterações em “\(name)”?" }
    var unsavedNewTitle: String { english ? "Save the new service?" : "Salvar o novo serviço?" }
    var unsavedMessage: String { english ? "If you discard them, your changes will be lost." : "Se você descartar, as alterações serão perdidas." }
    var discard: String { english ? "Discard" : "Descartar" }
    var keepEditing: String { english ? "Keep editing" : "Continuar editando" }
}
