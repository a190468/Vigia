import AppKit
import SwiftUI

/// Rascunho de e-mail para relatar um problema ou sugerir uma melhoria.
/// O app só abre o rascunho no programa de e-mail; quem envia é o usuário.
struct FeedbackDraft {
    enum Kind { case problem, suggestion }

    static let address = "contato@example.com"

    let kind: Kind
    let words: Words

    var url: URL? {
        let system = ProcessInfo.processInfo.operatingSystemVersion
        let versions = "NetScanner \(AppInfo.version)\r\nmacOS \(system.majorVersion).\(system.minorVersion).\(system.patchVersion)"
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = Self.address
        components.queryItems = [
            URLQueryItem(name: "subject", value: words.subject(kind)),
            URLQueryItem(name: "body", value: "\(words.prompts(kind).joined(separator: "\r\n\r\n\r\n"))\r\n\r\n\r\n---\r\n\(versions)")
        ]
        // Em `mailto`, alguns programas leem "+" como espaço.
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return components.url
    }
}

struct FeedbackView: View {
    @ObservedObject var store: MonitorStore
    let onClose: () -> Void
    @State private var copied = false
    @State private var mailFailed = false

    private var words: Words { Words(language: store.language) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            VStack(spacing: 0) {
                row(icon: "ladybug", title: words.problemTitle, detail: words.problemDetail) {
                    Button { write(.problem) } label: { buttonLabel(words.reportProblem) }
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut(.defaultAction)
                }
                Divider()
                row(icon: "lightbulb", title: words.ideaTitle, detail: words.ideaDetail) {
                    Button { write(.suggestion) } label: { buttonLabel(words.suggest) }
                }
                Divider()
                row(icon: "envelope", title: FeedbackDraft.address, detail: nil) {
                    Button(action: copyAddress) { buttonLabel(copied ? words.copied : words.copyEmail) }
                }
            }
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color(nsColor: .separatorColor), lineWidth: 0.5))

            Text(mailFailed ? words.mailFailed : words.versionsIncluded(AppInfo.shortVersion))
                .font(.callout)
                .foregroundStyle(mailFailed ? Color.red : Color.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: onClose) { Text(words.close).frame(minWidth: 60) }
                .keyboardShortcut(.cancelAction)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(22)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "ladybug")
                .font(.system(size: 22))
                .foregroundStyle(Color.accentColor)
                .frame(width: 46, height: 46)
                .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(words.heading).font(.title3.weight(.semibold)).accessibilityAddTraits(.isHeader)
                Text(words.subheading).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func row(icon: String, title: String, detail: String?, @ViewBuilder action: () -> some View) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 17))
                .foregroundStyle(detail == nil ? Color.secondary : Color.accentColor)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).fontWeight(.semibold).textSelection(.enabled)
                if let detail { Text(detail).font(.callout).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 8)
            action()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func buttonLabel(_ title: String) -> some View { Text(title).frame(width: 128) }

    private func write(_ kind: FeedbackDraft.Kind) {
        let workspace = NSWorkspace.shared
        if let url = FeedbackDraft(kind: kind, words: words).url, workspace.urlForApplication(toOpen: url) != nil, workspace.open(url) {
            mailFailed = false
        } else {
            copyAddress()
            mailFailed = true
        }
    }

    private func copyAddress() {
        NSPasteboard.general.clearContents()
        copied = NSPasteboard.general.setString(FeedbackDraft.address, forType: .string)
    }
}

extension Words {
    var feedbackTitle: String { english ? "Problem or Suggestion" : "Problema ou sugestão" }
}

private extension Words {
    var heading: String { english ? "Report a problem or suggest an improvement" : "Relatar um problema ou sugerir melhoria" }
    var subheading: String { english ? "Tell us what happened and, if you can, attach a screenshot." : "Conte o que aconteceu e, se puder, mande um print." }
    var problemTitle: String { english ? "Something didn't work" : "Algo não funcionou" }
    var problemDetail: String { english ? "Opens a draft for your report" : "Abre um rascunho para o relato" }
    var reportProblem: String { english ? "Report Problem…" : "Relatar problema…" }
    var ideaTitle: String { english ? "I have an idea" : "Tenho uma ideia" }
    var ideaDetail: String { english ? "Opens a draft for your idea" : "Abre um rascunho para a ideia" }
    var suggest: String { english ? "Suggest…" : "Sugerir melhoria…" }
    var copyEmail: String { english ? "Copy Email" : "Copiar e-mail" }
    var copied: String { english ? "Copied" : "Copiado" }
    var close: String { english ? "Close" : "Fechar" }
    var mailFailed: String { english ? "No email app opened. The address was copied: paste it in the email you use." : "Nenhum app de e-mail abriu. O endereço foi copiado: cole no e-mail que você usa." }
    func versionsIncluded(_ version: String) -> String {
        english ? "The NetScanner (\(version)) and macOS versions are already in the email text." : "As versões do NetScanner (\(version)) e do macOS já vão no texto do e-mail."
    }
    func subject(_ kind: FeedbackDraft.Kind) -> String {
        switch kind {
        case .problem: return english ? "NetScanner: problem" : "NetScanner: problema"
        case .suggestion: return english ? "NetScanner: suggestion" : "NetScanner: sugestão"
        }
    }
    func prompts(_ kind: FeedbackDraft.Kind) -> [String] {
        switch kind {
        case .problem: return english ? ["What happened?", "What were you doing at the time?"] : ["O que aconteceu?", "O que você estava fazendo na hora?"]
        case .suggestion: return english ? ["What could be better?", "How would it help?"] : ["O que pode melhorar?", "Em que isso ajudaria?"]
        }
    }
}
