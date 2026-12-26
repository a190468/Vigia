import Foundation

enum SettingsSelection: Hashable {
    case general
    case service(UUID)
    /// Rascunho de um serviço ainda não salvo.
    case newService
}

/// Campos do formulário. A porta é texto para que o valor digitado conte como edição antes de o campo perder o foco.
struct ServiceDraft: Equatable {
    var name: String
    var kind: CheckKind
    var host: String
    var port: String
    var serviceType: String
    var enabled: Bool

    init(_ monitor: ServiceMonitor = ServiceMonitor()) {
        name = monitor.name
        kind = monitor.kind
        host = monitor.host
        port = String(monitor.port)
        serviceType = monitor.serviceType
        enabled = monitor.enabled
    }

    enum Problem { case missingName, missingHost, invalidPort }

    var problem: Problem? {
        if trimmed(name).isEmpty { return .missingName }
        if kind != .bonjour && trimmed(host).isEmpty { return .missingHost }
        if kind == .tcp && validPort == nil { return .invalidPort }
        return nil
    }

    func applied(to monitor: ServiceMonitor) -> ServiceMonitor {
        var result = monitor
        result.name = trimmed(name)
        result.kind = kind
        result.host = trimmed(host)
        result.port = validPort ?? monitor.port
        result.serviceType = trimmed(serviceType)
        result.enabled = enabled
        return result
    }

    private var validPort: Int? {
        guard let value = Int(trimmed(port)), (1...65535).contains(value) else { return nil }
        return value
    }
    private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
}

/// Seleção e edição da janela de ajustes. O rascunho fica separado do store, então uma verificação
/// que termina durante a edição não altera o que está sendo digitado.
@MainActor
final class SettingsModel: ObservableObject {
    @Published private(set) var selection: SettingsSelection = .general
    @Published var draft = ServiceDraft() { didSet { if draft != oldValue { problem = nil } } }
    @Published private(set) var problem: ServiceDraft.Problem?
    /// Seleção pedida enquanto há edição não salva; espera a decisão do usuário.
    @Published var pendingSelection: SettingsSelection?

    private let store: MonitorStore
    private var selectionBeforeNew: SettingsSelection = .general

    init(store: MonitorStore) {
        self.store = store
        show(store.monitors.first.map { .service($0.id) } ?? .newService)
    }

    var selectedMonitor: ServiceMonitor? {
        guard case .service(let id) = selection else { return nil }
        return store.monitors.first { $0.id == id }
    }

    var hasChanges: Bool {
        switch selection {
        case .general: return false
        case .newService: return draft != ServiceDraft()
        case .service: return selectedMonitor.map { draft != ServiceDraft($0) } ?? false
        }
    }

    func select(_ target: SettingsSelection) {
        guard target != selection else { return }
        if hasChanges { pendingSelection = target } else { show(target) }
    }

    func discardAndSelect(_ target: SettingsSelection) { show(target) }

    func saveAndSelect(_ target: SettingsSelection) {
        if save() { show(target) }
    }

    @discardableResult
    func save() -> Bool {
        if let found = draft.problem {
            problem = found
            return false
        }
        if let monitor = selectedMonitor {
            store.update(draft.applied(to: monitor))
            show(selection)
        } else {
            let monitor = draft.applied(to: ServiceMonitor())
            store.add(monitor)
            // Formulário em branco para cadastrar o próximo; Cancelar leva ao serviço recém-adicionado.
            selectionBeforeNew = .service(monitor.id)
            show(.newService)
        }
        return true
    }

    /// Descarta a edição. Em um serviço novo, volta para o que estava selecionado antes.
    func cancel() {
        show(selection == .newService && !store.monitors.isEmpty ? selectionBeforeNew : selection)
    }

    /// Remove o serviço e seleciona o vizinho, ou o formulário vazio se era o último.
    func remove(_ monitor: ServiceMonitor) {
        guard let index = store.monitors.firstIndex(where: { $0.id == monitor.id }) else { return }
        store.remove(monitor)
        guard selection == .service(monitor.id) else { return }
        show(store.monitors.isEmpty ? .newService : .service(store.monitors[min(index, store.monitors.count - 1)].id))
    }

    private func show(_ target: SettingsSelection) {
        if target == .newService && selection != .newService { selectionBeforeNew = selection }
        selection = target
        draft = selectedMonitor.map { ServiceDraft($0) } ?? ServiceDraft()
        problem = nil
    }
}
