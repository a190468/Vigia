import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: MonitorStore
    @State private var editorItem: ServiceMonitor?
    private var words: Words { Words(language: store.language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(words.settings).font(.title2.weight(.semibold))
                    Text("NetScanner").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Button { editorItem = ServiceMonitor() } label: { Label(words.add, systemImage: "plus") }
                    .buttonStyle(.borderedProminent)
            }

            List {
                if store.monitors.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "dot.radiowaves.left.and.right").font(.title2).foregroundStyle(.secondary)
                        Text(words.noServicesTitle).font(.headline)
                        Text(words.noServices).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 28)
                }
                ForEach(store.monitors) { monitor in
                    HStack(spacing: 12) {
                        Circle().fill(color(for: monitor.status, enabled: monitor.enabled)).frame(width: 10, height: 10)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(monitor.name).fontWeight(.medium)
                            Text("\(monitor.kind.title) · \(monitor.targetDescription)").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Toggle(words.enabled, isOn: enabledBinding(for: monitor)).labelsHidden().toggleStyle(.switch).controlSize(.small)
                        Button(words.edit) { editorItem = monitor }.buttonStyle(.borderless)
                        Button(role: .destructive) { store.remove(monitor) } label: { Image(systemName: "trash") }.buttonStyle(.borderless)
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.inset)

            HStack {
                Text(words.interval)
                Picker("", selection: $store.intervalMinutes) {
                    ForEach([1, 5, 10, 15, 30, 60], id: \.self) { value in Text(words.minutes(value)).tag(value) }
                }.frame(width: 110)
                Spacer()
                Text(words.languageLabel).foregroundStyle(.secondary)
                Picker("", selection: $store.language) {
                    Text("Português (Brasil)").tag("pt-BR")
                    Text("English").tag("en")
                }.frame(width: 170)
            }
            .padding(.horizontal, 4)
        }
        .padding(20)
        .sheet(item: $editorItem) { item in
            MonitorEditor(monitor: item, language: store.language) { result in
                if store.monitors.contains(where: { $0.id == result.id }) { store.update(result) } else { store.add(result) }
                editorItem = nil
            } onCancel: { editorItem = nil }
        }
    }

    private func enabledBinding(for monitor: ServiceMonitor) -> Binding<Bool> {
        Binding(get: { store.monitors.first(where: { $0.id == monitor.id })?.enabled ?? false }, set: { value in
            guard var current = store.monitors.first(where: { $0.id == monitor.id }) else { return }
            current.enabled = value
            store.update(current)
        })
    }
    private func color(for status: CheckStatus, enabled: Bool) -> Color {
        guard enabled else { return .gray }
        switch status { case .healthy: return .green; case .failed: return .red; case .checking: return .blue; case .unknown: return .gray }
    }
}

struct MonitorEditor: View {
    @State var monitor: ServiceMonitor
    let language: String
    let onSave: (ServiceMonitor) -> Void
    let onCancel: () -> Void
    @State private var validationMessage: String?
    private var words: Words { Words(language: language) }

    init(monitor: ServiceMonitor, language: String, onSave: @escaping (ServiceMonitor) -> Void, onCancel: @escaping () -> Void) {
        _monitor = State(initialValue: monitor)
        self.language = language
        self.onSave = onSave
        self.onCancel = onCancel
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(words.serviceEditor).font(.title2.weight(.semibold))
            Form {
                TextField(words.name, text: $monitor.name)
                Picker(words.checkType, selection: $monitor.kind) {
                    Text(words.ping).tag(CheckKind.ping)
                    Text(words.tcp).tag(CheckKind.tcp)
                    Text(words.bonjour).tag(CheckKind.bonjour)
                }
                if monitor.kind == .ping || monitor.kind == .tcp {
                    TextField(words.host, text: $monitor.host)
                }
                if monitor.kind == .tcp {
                    TextField(words.port, value: $monitor.port, format: .number)
                }
                if monitor.kind == .bonjour {
                    TextField(words.bonjourType, text: $monitor.serviceType)
                    Text(words.exampleTypes).font(.caption).foregroundStyle(.secondary)
                }
                Toggle(words.enabled, isOn: $monitor.enabled)
            }
            if let validationMessage { Text(validationMessage).font(.caption).foregroundStyle(.red) }
            HStack {
                Spacer()
                Button(words.cancel, action: onCancel).keyboardShortcut(.cancelAction)
                Button(words.save) {
                    guard !monitor.name.trimmingCharacters(in: .whitespaces).isEmpty else { validationMessage = words.missingName; return }
                    if monitor.kind != .bonjour && monitor.host.trimmingCharacters(in: .whitespaces).isEmpty { validationMessage = words.missingHost; return }
                    if monitor.kind == .tcp && !(1...65535).contains(monitor.port) { validationMessage = words.invalidPort; return }
                    onSave(monitor)
                }.keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent)
            }
        }
        .padding(22).frame(width: 450)
    }
}

private extension Words {
    var add: String { english ? "Add service" : "Adicionar serviço" }
    var enabled: String { english ? "Enabled" : "Habilitado" }
    var edit: String { english ? "Edit" : "Editar" }
    var languageLabel: String { english ? "Language" : "Idioma" }
    var noServicesTitle: String { english ? "No services" : "Nenhum serviço" }
    var serviceEditor: String { english ? "Service" : "Serviço" }
    var name: String { english ? "Name" : "Nome" }
    var checkType: String { english ? "Check type" : "Tipo de validação" }
    var port: String { english ? "Port" : "Porta" }
    var bonjourType: String { english ? "Bonjour service type" : "Tipo de serviço Bonjour" }
    var cancel: String { english ? "Cancel" : "Cancelar" }
    var save: String { english ? "Save" : "Salvar" }
    var ping: String { "IP / Ping" }
    var tcp: String { english ? "TCP port" : "Porta TCP" }
    var bonjour: String { english ? "Bonjour service" : "Serviço Bonjour" }
    var host: String { english ? "IP / Host" : "IP / Host" }
    var exampleTypes: String { english ? "Examples: _ipp._tcp, _airplay._tcp, _googlecast._tcp, _smb._tcp, _ssh._tcp, _http._tcp, _hap._tcp, _matter._tcp" : "Ex.: _ipp._tcp, _airplay._tcp, _googlecast._tcp, _smb._tcp, _ssh._tcp, _http._tcp, _hap._tcp, _matter._tcp" }
    var missingName: String { english ? "Enter a name." : "Informe um nome." }
    var missingHost: String { english ? "Enter an IP address or host." : "Informe um IP ou host." }
    var invalidPort: String { english ? "Port must be between 1 and 65535." : "A porta precisa estar entre 1 e 65535." }
}
