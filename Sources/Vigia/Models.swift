import AppKit
import Combine
import Foundation
import Network

enum CheckKind: String, CaseIterable, Codable, Identifiable {
    case ping
    case tcp
    case bonjour

    var id: String { rawValue }
}

enum CheckStatus: String, Codable {
    case unknown, checking, healthy, failed
}

/// Resultado de uma verificação. `blocked` não diz nada sobre o serviço: o macOS ainda não liberou a rede local para o app.
enum CheckOutcome: Equatable {
    case healthy, failed, blocked
}

enum OverallStatus: Equatable {
    /// Monitoramento desligado ou nenhum serviço habilitado.
    case inactive
    /// Nenhuma falha, mas há serviço ainda sem resultado.
    case pending
    case healthy
    case failed
}

struct ServiceMonitor: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = ""
    var kind: CheckKind = .ping
    var host = ""
    var port = 443
    var serviceType = "_ipp._tcp"
    var enabled = true
    var status: CheckStatus = .unknown
    var lastChecked: Date?

    var targetDescription: String {
        switch kind {
        case .ping: return host
        case .tcp: return "\(host):\(port)"
        case .bonjour: return serviceType
        }
    }
}

@MainActor
final class MonitorStore: ObservableObject {
    static let shared = MonitorStore()
    @Published var monitors: [ServiceMonitor] = [] { didSet { persist() } }
    @Published var monitoringEnabled = false { didSet { persist(); scheduleChecks() } }
    @Published var intervalMinutes = 10 { didSet { persist(); scheduleChecks() } }
    /// Sem configuração salva, segue o idioma do macOS: português ou, nos demais casos, inglês.
    @Published var language = Locale.preferredLanguages.first?.hasPrefix("pt") == true ? "pt-BR" : "en" { didSet { persist() } }

    /// Último resultado concluído de cada serviço. Evita que o ícone perca o estado durante uma nova verificação.
    @Published private var lastResults: [UUID: Bool] = [:]

    /// Verificação em curso de cada serviço. Um resultado só vale se ainda for o da verificação mais recente.
    private var runningChecks: [UUID: UUID] = [:]
    /// Serviços que estavam em falha quando a verificação em curso começou.
    private var recheckingFailures: Set<UUID> = []

    /// Serviços não verificados por falta da permissão de Rede Local. Fica fora da configuração salva.
    @Published private(set) var blockedChecks: Set<UUID> = []
    private var blockedRetry: Timer?
    private let blockedRetryInterval: TimeInterval = 5

    /// Uma tentativa perdida não basta para o alerta: a falha só vale se estas tentativas seguidas falharem.
    private let failureAttempts = 3
    private let failureAttemptPause: Duration = .seconds(3)
    /// Com serviço em falha, verifica de novo neste prazo, para o alerta não durar o intervalo inteiro depois da volta.
    private let failureRetryInterval: TimeInterval = 60
    private var failureRetry: Timer?

    private var timer: Timer?
    /// Nome da época em que o app se chamava NetScanner. Trocá-lo apagaria os ajustes de quem já usa o Vigia.
    private let defaultsKey = "NetScanner.configuration.v1"

    init() { restore() }

    var overallColor: NSColor {
        let active = monitors.filter(\.enabled)
        guard monitoringEnabled, !active.isEmpty else { return .systemGray }
        if active.contains(where: { $0.status == .failed }) { return .systemRed }
        return active.allSatisfy { $0.status == .healthy } ? .systemGreen : .systemGray
    }

    var failedMonitors: [ServiceMonitor] {
        guard monitoringEnabled else { return [] }
        return monitors.filter { $0.enabled && lastResults[$0.id] == false }
    }

    var overallStatus: OverallStatus {
        let active = monitors.filter(\.enabled)
        guard monitoringEnabled, !active.isEmpty else { return .inactive }
        if !failedMonitors.isEmpty { return .failed }
        return active.allSatisfy { lastResults[$0.id] == true } ? .healthy : .pending
    }

    func add(_ monitor: ServiceMonitor) { monitors.append(monitor) }
    /// Grava os campos editáveis. O resultado da última verificação vem do store, não da cópia editada,
    /// e é descartado quando o tipo ou o destino mudam.
    func update(_ monitor: ServiceMonitor) {
        guard let index = monitors.firstIndex(where: { $0.id == monitor.id }) else { return }
        let current = monitors[index]
        var updated = monitor
        if current.kind != monitor.kind || current.targetDescription != monitor.targetDescription {
            forgetResults(of: monitor.id)
            updated.status = .unknown
            updated.lastChecked = nil
        } else {
            updated.status = current.status
            updated.lastChecked = current.lastChecked
        }
        monitors[index] = updated
    }
    func remove(_ monitor: ServiceMonitor) {
        forgetResults(of: monitor.id)
        monitors.removeAll { $0.id == monitor.id }
    }

    /// Em falha, inclusive enquanto a falha está sendo verificada de novo.
    func isFailing(_ monitor: ServiceMonitor) -> Bool {
        guard monitor.enabled else { return false }
        return monitor.status == .failed || (monitor.status == .checking && recheckingFailures.contains(monitor.id))
    }

    /// Sem resultado porque falta a permissão de Rede Local.
    func isBlocked(_ monitor: ServiceMonitor) -> Bool {
        monitor.enabled && blockedChecks.contains(monitor.id)
    }

    private func forgetResults(of id: UUID) {
        blockedChecks.remove(id)
        lastResults[id] = nil
        runningChecks[id] = nil
        recheckingFailures.remove(id)
    }

    func checkNow() {
        for monitor in monitors where monitor.enabled { check(monitor) }
    }

    func check(_ monitor: ServiceMonitor) {
        guard let index = monitors.firstIndex(where: { $0.id == monitor.id }) else { return }
        let id = monitor.id
        let run = UUID()
        runningChecks[id] = run
        if monitors[index].status == .failed { recheckingFailures.insert(id) }
        // Nas novas tentativas por falta de permissão, mantém o aviso em vez de piscar "Verificando".
        if !blockedChecks.contains(id) { monitors[index].status = .checking }
        // Uma falha já confirmada não precisa ser confirmada de novo.
        let attempts = recheckingFailures.contains(id) ? 1 : failureAttempts
        let pause = failureAttemptPause
        Task { [weak self] in
            var result = await NetworkCheck.run(monitor)
            for _ in 1..<attempts where result == .failed {
                try? await Task.sleep(for: pause)
                // Removido, alterado ou já em outra verificação: este resultado não interessa mais.
                guard self?.runningChecks[id] == run else { return }
                result = await NetworkCheck.run(monitor)
            }
            guard let self, self.runningChecks[id] == run,
                  let current = self.monitors.firstIndex(where: { $0.id == id }) else { return }
            self.runningChecks[id] = nil
            self.recheckingFailures.remove(id)
            if result == .blocked {
                self.lastResults[id] = nil
                self.blockedChecks.insert(id)
                self.monitors[current].status = .unknown
                self.scheduleBlockedRetry()
                return
            }
            self.blockedChecks.remove(id)
            self.lastResults[id] = result == .healthy
            self.monitors[current].status = result == .healthy ? .healthy : .failed
            self.monitors[current].lastChecked = Date()
            if result == .failed { self.scheduleFailureRetry() }
        }
    }

    /// Verifica de novo logo que a permissão for concedida, sem esperar o próximo intervalo.
    private func scheduleBlockedRetry() {
        guard monitoringEnabled, blockedRetry == nil else { return }
        blockedRetry = Timer.scheduledTimer(withTimeInterval: blockedRetryInterval, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.blockedRetry = nil
                guard self.monitoringEnabled else { return }
                for monitor in self.monitors where self.isBlocked(monitor) { self.check(monitor) }
            }
        }
    }

    private func scheduleFailureRetry() {
        guard monitoringEnabled, failureRetry == nil else { return }
        failureRetry = Timer.scheduledTimer(withTimeInterval: failureRetryInterval, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.failureRetry = nil
                guard self.monitoringEnabled else { return }
                // Quem já está sendo verificado agenda a próxima tentativa ao terminar, se falhar.
                for monitor in self.monitors where self.isFailing(monitor) && self.runningChecks[monitor.id] == nil { self.check(monitor) }
            }
        }
    }

    private func scheduleChecks() {
        timer?.invalidate()
        failureRetry?.invalidate()
        failureRetry = nil
        guard monitoringEnabled else { return }
        checkNow()
        timer = Timer.scheduledTimer(withTimeInterval: TimeInterval(max(1, intervalMinutes) * 60), repeats: true) { [weak self] _ in
            Task { @MainActor in self?.checkNow() }
        }
    }

    private struct SavedState: Codable {
        var monitors: [ServiceMonitor]
        var monitoringEnabled: Bool
        var intervalMinutes: Int
        var language: String
    }

    private func persist() {
        let state = SavedState(monitors: monitors, monitoringEnabled: monitoringEnabled, intervalMinutes: intervalMinutes, language: language)
        guard let data = try? JSONEncoder().encode(state) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }

    private func restore() {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let state = try? JSONDecoder().decode(SavedState.self, from: data) else { return }
        monitors = state.monitors.map { saved in
            // Uma verificação interrompida pelo encerramento do app não continua: volta a aguardar.
            guard saved.status == .checking else { return saved }
            var monitor = saved
            monitor.status = .unknown
            return monitor
        }
        monitoringEnabled = state.monitoringEnabled
        intervalMinutes = state.intervalMinutes
        language = state.language
    }
}

enum NetworkCheck {
    static func run(_ monitor: ServiceMonitor) async -> CheckOutcome {
        switch monitor.kind {
        case .ping: return await ping(monitor.host)
        case .tcp: return await tcp(monitor.host, port: monitor.port)
        case .bonjour: return await bonjour(monitor.serviceType)
        }
    }

    /// O NWPath informa quando é a permissão de Rede Local, e não a rede, que impede a conexão.
    private static func isDenied(_ path: NWPath?) -> Bool {
        path?.unsatisfiedReason == .localNetworkDenied
    }

    /// O /sbin/ping não distingue bloqueio de falha. Uma conexão UDP informa a permissão sem enviar dados.
    private static func isLocalNetworkDenied(for host: String) async -> Bool {
        guard !host.isEmpty else { return false }
        return await withCheckedContinuation { continuation in
            let connection = NWConnection(host: NWEndpoint.Host(host), port: 9, using: .udp)
            let gate = CompletionGate(continuation: continuation) { connection.cancel() }
            connection.stateUpdateHandler = { [weak connection] state in
                switch state {
                case .waiting, .failed: gate.finish(isDenied(connection?.currentPath))
                case .ready, .cancelled: gate.finish(false)
                default: break
                }
            }
            connection.start(queue: .global(qos: .utility))
            DispatchQueue.global().asyncAfter(deadline: .now() + 2) { gate.finish(false) }
        }
    }

    static func ping(_ host: String) async -> CheckOutcome {
        if await isLocalNetworkDenied(for: host) { return .blocked }
        let reachable = await Task.detached(priority: .utility) {
            guard !host.isEmpty else { return false }
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/sbin/ping")
            process.arguments = ["-c", "3", "-W", "2", host]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            do { try process.run(); process.waitUntilExit(); return process.terminationStatus == 0 }
            catch { return false }
        }.value
        return reachable ? .healthy : .failed
    }

    static func tcp(_ host: String, port: Int) async -> CheckOutcome {
        guard let nwPort = NWEndpoint.Port(rawValue: UInt16(clamping: port)), !host.isEmpty else { return .failed }
        return await withCheckedContinuation { continuation in
            let connection = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
            let gate = CompletionGate(continuation: continuation) { connection.cancel() }
            connection.stateUpdateHandler = { [weak connection] state in
                switch state {
                case .ready: gate.finish(.healthy)
                case .waiting where isDenied(connection?.currentPath): gate.finish(.blocked)
                case .failed, .cancelled: gate.finish(.failed)
                default: break
                }
            }
            connection.start(queue: .global(qos: .utility))
            DispatchQueue.global().asyncAfter(deadline: .now() + 2) { gate.finish(.failed) }
        }
    }

    static func bonjour(_ type: String) async -> CheckOutcome {
        await withCheckedContinuation { continuation in
            let browser = NWBrowser(for: .bonjour(type: type, domain: "local."), using: .tcp)
            let gate = CompletionGate(continuation: continuation) { browser.cancel() }
            browser.browseResultsChangedHandler = { results, _ in if !results.isEmpty { gate.finish(.healthy) } }
            browser.stateUpdateHandler = { state in 
                switch state {
                // -65570 (kDNSServiceErr_PolicyDenied): o Bonjour informa assim a falta da permissão.
                case .waiting(.dns(-65570)), .failed(.dns(-65570)): gate.finish(.blocked)
                case .failed: gate.finish(.failed)
                default: break
                }
            }
            browser.start(queue: .global(qos: .utility))
            DispatchQueue.global().asyncAfter(deadline: .now() + 4) { gate.finish(.failed) }
        }
    }
}

private final class CompletionGate<Outcome: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Outcome, Never>?
    private let cleanup: @Sendable () -> Void

    init(continuation: CheckedContinuation<Outcome, Never>, cleanup: @escaping @Sendable () -> Void) {
        self.continuation = continuation
        self.cleanup = cleanup
    }

    func finish(_ result: Outcome) {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        guard let pending else { return }
        cleanup()
        pending.resume(returning: result)
    }
}
