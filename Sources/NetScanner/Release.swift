import Foundation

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
