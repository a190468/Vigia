import AppKit
import Combine
import SwiftUI

// O app usa AppKit no ciclo de vida porque uma cena `Settings` do SwiftUI, sendo a única,
// tem a janela aberta pelo macOS ao iniciar.
@main
enum NetScannerApp {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = NetScannerApplicationDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class NetScannerApplicationDelegate: NSObject, NSApplicationDelegate {
    private let store = MonitorStore.shared
    private let updater = Updater()
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private var settingsWindow: NSWindow?
    private var aboutWindow: NSWindow?
    private var newsWindow: NSWindow?
    private var feedbackWindow: NSWindow?
    private let newsModel = NewsModel()
    private var storeObserver: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        ScriptUpdate.installed()?.finishRename()
        NSApp.mainMenu = makeMainMenu()
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.imagePosition = .imageOnly
            button.target = self
            button.action = #selector(togglePopover(_:))
        }
        statusItem = item
        popover.behavior = .transient
        popover.contentSize = NSSize(width: MenuPopover.width, height: 310)
        popover.contentViewController = NSHostingController(rootView: MenuPopover(
            store: store,
            updater: updater,
            onOpenNews: { [weak self] in self?.showNews() },
            onOpenSettings: { [weak self] in self?.showSettings(nil) },
            onOpenFeedback: { [weak self] in self?.showFeedback() },
            onOpenAbout: { [weak self] in self?.showAbout() }
        ))
        updateStatusIcon()
        updater.checkIfNeeded()
        // objectWillChange dispara antes da mudança; o despacho assíncrono lê o valor já atualizado.
        storeObserver = store.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in
                guard let self else { return }
                self.updateStatusIcon()
                let words = Words(language: self.store.language)
                self.settingsWindow?.title = words.settings
                self.aboutWindow?.title = words.aboutTitle
                self.newsWindow?.title = words.newsTitle
                self.feedbackWindow?.title = words.feedbackTitle
            }
    }

    private func updateStatusIcon() {
        guard let button = statusItem?.button else { return }
        let status = store.overallStatus
        let description = Words(language: store.language).statusDescription(status, failed: store.failedMonitors.map(\.name))
        button.image = StatusIcon.image(for: status)
        button.toolTip = description
        button.setAccessibilityLabel(description)
    }

    @objc private func showSettings(_ sender: Any?) {
        popover.performClose(sender)
        let window = settingsWindow ?? makeSettingsWindow()
        settingsWindow = window
        window.title = Words(language: store.language).settings
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(sender)
    }

    private func makeSettingsWindow() -> NSWindow {
        let content = SettingsView(store: store, model: SettingsModel(store: store)).frame(minWidth: 700, minHeight: 480)
        let window = NSWindow(contentViewController: NSHostingController(rootView: content))
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        // A coluna lateral ocupa a altura toda, por baixo dos botões da janela.
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.setContentSize(NSSize(width: 760, height: 620))
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.center()
        return window
    }

    private func showAbout() {
        popover.performClose(nil)
        let window = aboutWindow ?? makeAboutWindow()
        aboutWindow = window
        window.title = Words(language: store.language).aboutTitle
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeAboutWindow() -> NSWindow {
        let controller = NSHostingController(rootView: AboutView(store: store) { [weak self] in
            self?.aboutWindow?.performClose(nil)
        })
        // A janela acompanha a altura do conteúdo, que muda com o idioma.
        controller.sizingOptions = [.preferredContentSize]
        let window = NSWindow(contentViewController: controller)
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.center()
        return window
    }

    private func showNews() {
        popover.performClose(nil)
        let window = newsWindow ?? makeNewsWindow()
        newsWindow = window
        // Aberta de novo, começa na versão atual; já aberta ou minimizada, mantém a seleção.
        if !window.isVisible && !window.isMiniaturized { newsModel.selectCurrent() }
        window.title = Words(language: store.language).newsTitle
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeNewsWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: NewsView(store: store, model: newsModel) { [weak self] in
            self?.newsWindow?.performClose(nil)
        }))
        window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        // A coluna lateral ocupa a altura toda, como na janela de ajustes.
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.setContentSize(NSSize(width: 700, height: 640))
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.center()
        return window
    }

    private func showFeedback() {
        popover.performClose(nil)
        // Uma janela nova a cada abertura, para não guardar o aviso ou o "Copiado" da vez anterior.
        let window = feedbackWindow.flatMap { $0.isVisible ? $0 : nil } ?? makeFeedbackWindow()
        feedbackWindow = window
        window.title = Words(language: store.language).feedbackTitle
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeFeedbackWindow() -> NSWindow {
        let controller = NSHostingController(rootView: FeedbackView(store: store) { [weak self] in
            self?.feedbackWindow?.performClose(nil)
        })
        // A janela acompanha a altura do conteúdo, que muda com o idioma e com o aviso.
        controller.sizingOptions = [.preferredContentSize]
        let window = NSWindow(contentViewController: controller)
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.center()
        return window
    }

    /// Menu mínimo para manter os atalhos de teclado (copiar, colar, fechar) na janela de ajustes.
    private func makeMainMenu() -> NSMenu {
        let main = NSMenu()
        func add(_ title: String, _ items: [NSMenuItem]) {
            let menu = NSMenu(title: title)
            items.forEach(menu.addItem)
            let item = NSMenuItem()
            item.submenu = menu
            main.addItem(item)
        }
        let settings = NSMenuItem(title: "Ajustes…", action: #selector(showSettings(_:)), keyEquivalent: ",")
        settings.target = self
        let redo = NSMenuItem(title: "Refazer", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        add("Vigia", [
            settings,
            NSMenuItem(title: "Sair", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        ])
        add("Editar", [
            NSMenuItem(title: "Desfazer", action: Selector(("undo:")), keyEquivalent: "z"),
            redo,
            NSMenuItem(title: "Recortar", action: #selector(NSText.cut(_:)), keyEquivalent: "x"),
            NSMenuItem(title: "Copiar", action: #selector(NSText.copy(_:)), keyEquivalent: "c"),
            NSMenuItem(title: "Colar", action: #selector(NSText.paste(_:)), keyEquivalent: "v"),
            NSMenuItem(title: "Selecionar Tudo", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        ])
        add("Janela", [
            NSMenuItem(title: "Fechar", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        ])
        return main
    }

    @objc private func togglePopover(_ sender: Any?) {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            // Se não havia internet ao iniciar, tenta de novo aqui.
            updater.checkIfNeeded()
            // Sem o foco, o macOS desenha os controles em cinza e a chave ligada parece desligada.
            // Ativar o app não basta: com os Ajustes abertos, o foco iria para aquela janela.
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}

enum AppIcon {
    static let image: NSImage = {
        guard let url = Bundle.module.url(forResource: "AppIcon", withExtension: "png"),
              let image = NSImage(contentsOf: url) else {
            return NSImage(systemSymbolName: "dot.radiowaves.left.and.right", accessibilityDescription: "Vigia")!
        }
        return image
    }()
}
