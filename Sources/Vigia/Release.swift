import Foundation

struct ReleaseNote: Identifiable {
    /// Nome de um SF Symbol disponível no macOS 13.
    let symbol: String
    let title: (pt: String, en: String)
    let detail: (pt: String, en: String)
    var id: String { title.pt }
}

/// Novidades de cada versão, da mais nova para a mais antiga.
/// Ao mudar `CFBundleShortVersionString` no AppInfo.plist, inclua a versão aqui.
struct Release: Identifiable {
    let version: String
    let date: DateComponents
    let title: (pt: String, en: String)
    let notes: [ReleaseNote]
    var id: String { version }

    static let all = [
        Release(
            version: "0.4.1",
            date: DateComponents(year: 2026, month: 12, day: 28),
            title: ("Menos alarmes falsos", "Fewer false alarms"),
            notes: [
                ReleaseNote(
                    symbol: "checkmark.shield",
                    title: ("Falha confirmada", "Confirmed issues"),
                    detail: ("Uma conexão perdida não gera mais alerta. O Vigia tenta três vezes seguidas antes de mostrar a falha.",
                             "A single lost connection no longer raises an alert. Vigia tries three times in a row before showing an issue.")
                ),
                ReleaseNote(
                    symbol: "arrow.clockwise",
                    title: ("Volta mais rápida ao verde", "Faster return to green"),
                    detail: ("Enquanto um serviço está em falha, ele é verificado a cada minuto, sem esperar o intervalo.",
                             "While a service has an issue, it is checked every minute, without waiting for the interval.")
                )
            ]
        ),
        Release(
            version: "0.4.0",
            date: DateComponents(year: 2026, month: 12, day: 26),
            title: ("Vigia para todos", "Vigia for everyone"),
            notes: [
                ReleaseNote(
                    symbol: "square.and.arrow.down",
                    title: ("Instalação por DMG", "DMG installer"),
                    detail: ("O Vigia pode ser baixado pronto, para Macs com Apple Silicon ou Intel, com um manual de instalação.",
                             "Vigia can be downloaded ready to use, for Apple Silicon and Intel Macs, with an installation guide.")
                ),
                ReleaseNote(
                    symbol: "arrow.down.circle",
                    title: ("Atualização sem ferramentas", "Updates without extra tools"),
                    detail: ("Instalado pelo DMG, o app busca a versão nova no GitHub ao abrir, confere o arquivo e se atualiza pelo botão Atualizar.",
                             "When installed from the DMG, the app looks for a new version on GitHub when it opens, checks the file and updates with the Update button.")
                ),
                ReleaseNote(
                    symbol: "globe",
                    title: ("Idioma do Mac", "Your Mac's language"),
                    detail: ("Na primeira abertura, o app usa português ou inglês conforme o macOS. Quem já usava mantém o idioma escolhido.",
                             "The first time it opens, the app uses Portuguese or English to match macOS. Existing users keep their chosen language.")
                )
            ]
        ),
        Release(
            version: "0.3.2",
            date: DateComponents(year: 2026, month: 12, day: 26),
            title: ("Novo e-mail de contato", "New contact email"),
            notes: [
                ReleaseNote(
                    symbol: "envelope",
                    title: ("Novo e-mail de contato", "New contact email"),
                    detail: ("Problemas e sugestões agora vão para app.a190468@gmail.com.",
                             "Problems and suggestions now go to app.a190468@gmail.com.")
                )
            ]
        ),
        Release(
            version: "0.3.1",
            date: DateComponents(year: 2026, month: 12, day: 26),
            title: ("Serviços em uma linha", "One-line services"),
            notes: [
                ReleaseNote(
                    symbol: "list.bullet",
                    title: ("Serviços em uma linha", "One-line services"),
                    detail: ("No menu, nome e endereço ficam lado a lado. Com tudo certo, só a bolinha verde aparece, sem o “OK”. Se um texto for cortado, pare o ponteiro sobre ele para ver tudo.",
                             "In the menu, name and address sit side by side. When all is well, only the green dot appears, without the “OK”. If a text is cut off, hover over it to see it all.")
                )
            ]
        ),
        Release(
            version: "0.3.0",
            date: DateComponents(year: 2026, month: 12, day: 26),
            title: ("Nome e ícone novos", "New name and icon"),
            notes: [
                ReleaseNote(
                    symbol: "eye",
                    title: ("Nome e ícone novos", "New name and icon"),
                    detail: ("O NetScanner agora se chama Vigia, com uma escotilha no ícone. Os serviços e os ajustes continuam os mesmos.",
                             "NetScanner is now called Vigia, with a porthole icon. Your services and settings stay the same.")
                ),
                ReleaseNote(
                    symbol: "arrow.down.circle",
                    title: ("Aviso de versão nova", "New version notice"),
                    detail: ("Ao abrir, o app verifica se há versão mais nova. Se houver, o menu mostra o botão Atualizar.",
                             "When it opens, the app checks for a newer version. If there is one, the menu shows an Update button.")
                ),
                ReleaseNote(
                    symbol: "lock.shield",
                    title: ("Aviso de falta de permissão", "Missing permission notice"),
                    detail: ("Sem acesso à rede local, o menu mostra “Sem permissão” em vez de “Falha” e verifica de novo após a liberação.",
                             "Without local network access, the menu shows “No permission” instead of “Issue” and checks again once access is allowed.")
                ),
                ReleaseNote(
                    symbol: "envelope",
                    title: ("Problema ou sugestão", "Problem or suggestion"),
                    detail: ("Relate um problema ou sugira algo pelo menu. O e-mail já leva as versões do app e do macOS.",
                             "Report a problem or suggest something from the menu. The email already includes the app and macOS versions.")
                ),
                ReleaseNote(
                    symbol: "slider.horizontal.3",
                    title: ("Intervalo e idioma sempre à vista", "Interval and language always in view"),
                    detail: ("Nos ajustes, os dois ficam embaixo da lista de serviços.",
                             "In Settings, both sit below the service list.")
                ),
                ReleaseNote(
                    symbol: "info.circle",
                    title: ("Sobre mais direto", "Simpler About window"),
                    detail: ("Mostra o commit instalado. As novidades agora ficam só nesta janela.",
                             "It shows the installed commit. What's new now appears only in this window.")
                ),
                ReleaseNote(
                    symbol: "wrench.and.screwdriver",
                    title: ("Correções", "Fixes"),
                    detail: ("O formulário fica em branco depois de adicionar um serviço, e a chave Monitorar não parece mais desligada quando está ligada.",
                             "The form is cleared after you add a service, and the Monitoring switch no longer looks off when it is on.")
                )
            ]
        ),
        Release(
            version: "0.2.0",
            date: DateComponents(year: 2026, month: 12, day: 26),
            title: ("Ajustes em duas colunas", "Two-column settings"),
            notes: [
                ReleaseNote(
                    symbol: "sidebar.left",
                    title: ("Ajustes em duas colunas", "Two-column settings"),
                    detail: ("Lista de serviços à esquerda, dados do selecionado à direita.",
                             "Service list on the left, details of the selected one on the right.")
                ),
                ReleaseNote(
                    symbol: "arrow.clockwise",
                    title: ("Verificar agora", "Check now"),
                    detail: ("Um serviço em falha pode ser verificado sozinho, sem esperar o intervalo.",
                             "A failing service can be checked on its own, without waiting for the interval.")
                ),
                ReleaseNote(
                    symbol: "checkmark.shield",
                    title: ("Confirmação antes de perder dados", "Confirmation before losing data"),
                    detail: ("O app pergunta antes de remover um serviço ou de trocar de tela com uma edição não salva.",
                             "The app asks before removing a service or leaving a screen with unsaved edits.")
                )
            ]
        ),
        Release(
            version: "0.1.0",
            date: DateComponents(year: 2026, month: 12, day: 26),
            title: ("Primeira versão", "First version"),
            notes: [
                ReleaseNote(
                    symbol: "network",
                    title: ("Três tipos de verificação", "Three types of check"),
                    detail: ("IP por ping, porta TCP e serviço Bonjour.",
                             "IP by ping, TCP port and Bonjour service.")
                ),
                ReleaseNote(
                    symbol: "checkmark.circle",
                    title: ("Ícone com estado", "Status icon"),
                    detail: ("A barra de menus mostra se está tudo OK ou se há falha. Sem resultado, o radar fica sem selo.",
                             "The menu bar shows whether everything is OK or something failed. With no result yet, the radar has no badge.")
                ),
                ReleaseNote(
                    symbol: "timer",
                    title: ("Intervalo configurável", "Configurable interval"),
                    detail: ("De 1 a 60 minutos, começando em 10.", "From 1 to 60 minutes, starting at 10.")
                ),
                ReleaseNote(
                    symbol: "globe",
                    title: ("Português e inglês", "Portuguese and English"),
                    detail: ("O idioma é escolhido em Ajustes.", "Choose the language in Settings.")
                )
            ]
        )
    ]
}
