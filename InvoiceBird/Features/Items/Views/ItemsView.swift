import SwiftData
import SwiftUI

/// Settings › Items: the autosave switch, then the saved items A to Z; tap one to edit it.
struct ItemsView: View {
    @State private var model: SavedItemsModel
    @State private var search = ""
    @State private var editing: SavedItemEditTarget?
    @State private var saveFailed = false
    @Query private var items: [SavedItem]

    init(settings: BusinessProfile, context: ModelContext) {
        _model = State(initialValue: SavedItemsModel(settings: settings, context: context))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                autosave
                list
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 32)
            .readableWidth()
        }
        .scrollDismissesKeyboard(.interactively)
        .screenTitle("Items", plusLabel: "New Item", displayMode: .inline) { editing = .new }
        // On a pushed screen the automatic mode keeps the field hidden until the list is pulled down.
        .searchable(
            text: $search,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search name or description",
        )
        .autocorrectionDisabled()
        .sheet(item: $editing) { target in
            SavedItemEditView(target: target, settings: model.settings, context: model.context)
                .tint(Theme.accent)
        }
        .saveFailedAlert(isPresented: $saveFailed)
    }

    private var autosave: some View {
        VStack(alignment: .leading, spacing: 6) {
            Card {
                CardRow(minHeight: 50) {
                    Toggle("Autosave new items", isOn: Binding(
                        get: { model.settings.autosavesItems },
                        set: { value in $saveFailed.attempt { try model.setAutosaves(value) } },
                    ))
                    .toggleStyle(.switch)
                    .tint(Theme.accent)
                }
            }
            Footnote(text: String(
                localized: "New items on your invoices are added to this list. Changing an item here never changes past invoices." // swiftlint:disable:this line_length
            ))
        }
    }

    @ViewBuilder private var list: some View {
        let rows = model.rows(items, search: search)
        if items.isEmpty {
            EmptyStateCard(
                systemImage: "tag",
                title: "No saved items",
                message: model.settings.autosavesItems
                    ? "Items you add to an invoice are saved here. You can also tap + to add one now."
                    : "Tap + to add one.",
            )
        } else if rows.isEmpty {
            ContentUnavailableView.search(text: search)
        } else {
            Card {
                LazyVStack(spacing: 0) {
                    ForEach(rows) { row in
                        if row.id != rows.first?.id {
                            CardDivider()
                        }
                        Button { editing = .edit(row.item) } label: {
                            SavedItemRow(title: row.title, detail: row.detail, price: row.price, tax: row.tax)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

#if DEBUG
    @MainActor private func previewItems(empty: Bool = false) -> some View {
        let container = AppModelContainer.preview
        let context = container.mainContext
        if empty {
            try? context.delete(model: SavedItem.self)
        }
        let profile = (try? BusinessProfile.current(in: context)) ?? BusinessProfile(name: "Preview")
        return NavigationStack { ItemsView(settings: profile, context: context) }
            .modelContainer(container)
    }

    #Preview("Items") {
        previewItems()
    }

    #Preview("Items, dark") {
        previewItems()
            .preferredColorScheme(.dark)
    }

    #Preview("Items, none saved") {
        previewItems(empty: true)
    }
#endif
