import AppKit
import Combine
import Foundation
import Network

enum CheckKind: String, CaseIterable, Codable, Identifiable {
    case ping
    case tcp
    case bonjour

    var id: String { rawValue }
    var title: String {
        switch self {
        case .ping: return "IP / Ping"
        case .tcp: return "Porta TCP"
        case .bonjour: return "Serviço Bonjour"
        }
    }
}

enum CheckStatus: String, Codable {
    case unknown, checking, healthy, failed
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
    @Published var language = "pt-BR" { didSet { persist() } }

    /// Último resultado concluído de cada serviço. Evita que o ícone perca o estado durante uma nova verificação.
    @Published private var lastResults: [UUID: Bool] = [:]

    private var timer: Timer?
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
    func update(_ monitor: ServiceMonitor) {
        guard let index = monitors.firstIndex(where: { $0.id == monitor.id }) else { return }
        if monitors[index].kind != monitor.kind || monitors[index].targetDescription != monitor.targetDescription {
            lastResults[monitor.id] = nil
        }
        monitors[index] = monitor
    }
    func remove(_ monitor: ServiceMonitor) { monitors.removeAll { $0.id == monitor.id } }

    func checkNow() {
        for monitor in monitors where monitor.enabled { check(monitor) }
    }

    private func check(_ monitor: ServiceMonitor) {
        guard let index = monitors.firstIndex(where: { $0.id == monitor.id }) else { return }
        monitors[index].status = .checking
        let id = monitor.id
        Task { [weak self] in
            let result: Bool
            switch monitor.kind {
            case .ping: result = await NetworkCheck.ping(monitor.host)
            case .tcp: result = await NetworkCheck.tcp(monitor.host, port: monitor.port)
            case .bonjour: result = await NetworkCheck.bonjour(monitor.serviceType)
            }
            guard let self, let current = self.monitors.firstIndex(where: { $0.id == id }) else { return }
            self.lastResults[id] = result
            self.monitors[current].status = result ? .healthy : .failed
            self.monitors[current].lastChecked = Date()
        }
    }

    private func scheduleChecks() {
        timer?.invalidate()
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
        monitors = state.monitors
        monitoringEnabled = state.monitoringEnabled
        intervalMinutes = state.intervalMinutes
        language = state.language
    }
}

enum NetworkCheck {
    static func ping(_ host: String) async -> Bool {
        await Task.detached(priority: .utility) {
            guard !host.isEmpty else { return false }
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/sbin/ping")
            process.arguments = ["-c", "3", "-W", "2", host]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            do { try process.run(); process.waitUntilExit(); return process.terminationStatus == 0 }
            catch { return false }
        }.value
    }

    static func tcp(_ host: String, port: Int) async -> Bool {
        guard let nwPort = NWEndpoint.Port(rawValue: UInt16(clamping: port)), !host.isEmpty else { return false }
        return await withCheckedContinuation { continuation in
            let connection = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
            let gate = CompletionGate(continuation: continuation) { connection.cancel() }
            connection.stateUpdateHandler = { state in
                switch state {
                case .ready: gate.finish(true)
                case .failed, .cancelled: gate.finish(false)
                default: break
                }
            }
            connection.start(queue: .global(qos: .utility))
            DispatchQueue.global().asyncAfter(deadline: .now() + 2) { gate.finish(false) }
        }
    }

    static func bonjour(_ type: String) async -> Bool {
        await withCheckedContinuation { continuation in
            let browser = NWBrowser(for: .bonjour(type: type, domain: "local."), using: .tcp)
            let gate = CompletionGate(continuation: continuation) { browser.cancel() }
            browser.browseResultsChangedHandler = { results, _ in if !results.isEmpty { gate.finish(true) } }
            browser.stateUpdateHandler = { state in if case .failed = state { gate.finish(false) } }
            browser.start(queue: .global(qos: .utility))
            DispatchQueue.global().asyncAfter(deadline: .now() + 4) { gate.finish(false) }
        }
    }
}

private final class CompletionGate: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Bool, Never>?
    private let cleanup: @Sendable () -> Void

    init(continuation: CheckedContinuation<Bool, Never>, cleanup: @escaping @Sendable () -> Void) {
        self.continuation = continuation
        self.cleanup = cleanup
    }

    func finish(_ result: Bool) {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        guard let pending else { return }
        cleanup()
        pending.resume(returning: result)
    }
}
