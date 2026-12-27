import SwiftUI

/// Versão selecionada na janela. Fica fora da view porque a janela é reaproveitada entre uma abertura e outra.
@MainActor
final class NewsModel: ObservableObject {
    @Published var selectedVersion = ""

    init() { selectCurrent() }

    func selectCurrent() {
        selectedVersion = (Release.all.first(where: \.isCurrent) ?? Release.all[0]).version
    }
}

struct NewsView: View {
    @ObservedObject var store: MonitorStore
    @ObservedObject var model: NewsModel
    let onClose: () -> Void

    private var words: Words { Words(language: store.language) }
    private var selected: Release { Release.all.first { $0.version == model.selectedVersion } ?? Release.all[0] }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .frame(width: 220)
                .background(SidebarBackground().ignoresSafeArea())
            Divider().ignoresSafeArea()
            VStack(spacing: 0) {
                ReleasePane(release: selected, words: words)
                footer
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(words.newsTitle)
                .font(.callout.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 10).padding(.top, 6).padding(.bottom, 6)
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(Release.all) { release in
                        SidebarRow(title: words.version(release), subtitle: words.subtitle(release), isSelected: release.version == model.selectedVersion) {
                            Image(systemName: release.isCurrent ? "sparkles" : "clock").foregroundStyle(.secondary).accessibilityHidden(true)
                        } action: { model.selectedVersion = release.version }
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private var footer: some View {
        VStack(spacing: 16) {
            Divider()
            HStack {
                Spacer()
                Button(action: onClose) { Text(words.close).frame(minWidth: 60) }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    // Um botão só comporta um atalho; este, invisível, faz o Esc fechar também.
                    .background(
                        Button("", action: onClose).keyboardShortcut(.cancelAction).opacity(0).focusable(false).accessibilityHidden(true)
                    )
            }
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 20)
    }
}

private struct ReleasePane: View {
    let release: Release
    let words: Words

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(words.version(release)).font(.system(size: 22, weight: .semibold)).accessibilityAddTraits(.isHeader)
            Text(words.subtitle(release)).foregroundStyle(.secondary).padding(.top, 4)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(release.notes) { note in NoteRow(note: note, english: words.english) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 20)
            }
            // Cada versão começa no topo da lista.
            .id(release.id)
        }
        .padding(.horizontal, 28)
        .padding(.top, 8)
    }
}

private struct NoteRow: View {
    let note: ReleaseNote
    let english: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: note.symbol)
                .font(.system(size: 20))
                .foregroundStyle(Color.accentColor)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(english ? note.title.en : note.title.pt).fontWeight(.semibold)
                Text(english ? note.detail.en : note.detail.pt).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

private extension Release {
    var isCurrent: Bool { version == AppInfo.shortVersion }
}

extension Words {
    var newsTitle: String { english ? "What's New" : "Novidades" }
}

private extension Words {
    var close: String { english ? "Close" : "Fechar" }
    func version(_ release: Release) -> String { english ? "Version \(release.version)" : "Versão \(release.version)" }
    func subtitle(_ release: Release) -> String {
        if release.isCurrent { return english ? "Current version" : "Versão atual" }
        return english ? release.title.en : release.title.pt
    }
}
