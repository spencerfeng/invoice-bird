import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Your Business's logo row: add (from Photos or Files), or adjust and remove (confirmed). A picked image opens Adjust
/// Logo.
struct LogoRow: View {
    let settings: BusinessProfile
    @Environment(\.modelContext) private var context
    @State private var photo: PhotosPickerItem?
    @State private var pickingPhoto = false
    @State private var pickingFile = false
    @State private var editor: LogoEditorModel?
    @State private var confirmingRemove = false
    /// The picked or saved image can't be read.
    @State private var imageFailed = false
    /// A picked image is being brought in: Add shows a spinner and can't be tapped twice.
    @State private var importing = false
    @State private var removeFailed = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Card {
            CardRow(minHeight: 76) {
                if ListRowLayout(typeSize) == .stacked {
                    // The buttons go under the tile and text at accessibility sizes, so no word breaks mid-word.
                    VStack(alignment: .leading, spacing: 10) {
                        tile
                        caption
                        HStack(spacing: 20) { actions }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 6)
                } else {
                    tile
                    caption
                    Spacer(minLength: 4)
                    actions
                }
            }
            .buttonStyle(.plain)
            .padding(.vertical, 6)
        }
        .photosPicker(isPresented: $pickingPhoto, selection: $photo, matching: .images)
        .fileImporter(isPresented: $pickingFile, allowedContentTypes: [.image]) { result in
            if case let .success(url) = result {
                Task {
                    // Read off the main thread: a file only in iCloud Drive downloads first.
                    let data = await Task.detached {
                        let reading = url.startAccessingSecurityScopedResource()
                        defer {
                            if reading {
                                url.stopAccessingSecurityScopedResource()
                            }
                        }
                        return try? Data(contentsOf: url)
                    }.value
                    await open(data)
                }
            }
        }
        .onChange(of: photo) { _, item in
            guard let item else { return }
            photo = nil
            Task {
                await open(try? item.loadTransferable(type: Data.self))
            }
        }
        .sheet(item: $editor) { editor in
            LogoCropView(
                model: editor,
                settings: settings,
                nextNumber: NumberFormatModel.preview(
                    prefix: settings.numberPrefix,
                    nextNumber: settings.nextInvoiceNumber,
                    in: context,
                ),
            )
            .tint(Theme.accent)
        }
        .saveFailedAlert(isPresented: $removeFailed)
        .alert("Couldn't Use That Image", isPresented: $imageFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try another image, such as a PNG or a photo.")
        }
    }

    private var caption: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Logo").font(.subheadline.weight(.semibold))
            Text("Shown at the top of every PDF")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
        }
    }

    @ViewBuilder private var actions: some View {
        if settings.hasLogo {
            Button(action: adjust) {
                actionLabel(Text("Adjust"), color: Theme.accent)
            }
            Button { confirmingRemove = true } label: {
                actionLabel(Text("Remove"), color: Theme.danger)
            }
            // An alert, not the shared confirmation: that's a popover beside this small button, too narrow for its
            // message at the largest text sizes.
            .alert("Remove Logo", isPresented: $confirmingRemove) {
                Button("Remove Logo", role: .destructive) {
                    $removeFailed.attempt { try settings.removeLogo(in: context) }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your logo comes off every PDF. Your business name stays at the top.")
            }
        } else if importing {
            ProgressView()
                .accessibilityLabel(Text("Adding logo"))
        } else {
            Menu {
                Button("Choose from Photos", systemImage: "photo") { pickingPhoto = true }
                Button("Choose a File", systemImage: "folder") { pickingFile = true }
            } label: {
                actionLabel(Text("Add"), color: Theme.accent)
            }
        }
    }

    /// At least 44 pt tall, so each action is easy to tap at every text size.
    private func actionLabel(_ title: Text, color: Color) -> some View {
        title
            .fontWeight(.semibold)
            .foregroundStyle(color)
            .frame(minHeight: 44)
            .contentShape(.rect)
    }

    private var tile: some View {
        LogoTile(logo: settings.logoProcessedData) {
            Image(systemName: "photo")
        }
    }

    /// Brings the picked image in (at most 2400 pixels) and opens Adjust Logo.
    private func open(_ data: Data?) async {
        importing = true
        defer { importing = false }
        guard
            let data,
            let model = try? await LogoEditorModel.importing(data, settings: settings, context: context)
        else {
            imageFailed = true
            return
        }
        editor = model
    }

    private func adjust() {
        if let model = LogoEditorModel.adjusting(settings, context: context) {
            editor = model
        } else {
            imageFailed = true
        }
    }
}

#if DEBUG
    @MainActor private func previewLogoRow() -> some View {
        let context = AppModelContainer.preview.mainContext
        let profile = (try? BusinessProfile.current(in: context)) ?? BusinessProfile(name: "Preview")
        return LogoRow(settings: profile)
            .padding()
            .background(Theme.background)
            .modelContainer(AppModelContainer.preview)
    }

    #Preview("Logo row") {
        previewLogoRow()
    }

    #Preview("Logo row, dark") {
        previewLogoRow()
            .preferredColorScheme(.dark)
    }
#endif
