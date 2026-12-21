import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// The Logo row on Your business: "Shown at the top of every PDF". Add (from Photos or Files), or Adjust and
/// Remove (asked first). A picked image opens Adjust Logo.
struct LogoRow: View {
    let settings: BusinessProfile
    @Environment(\.modelContext) private var context
    @State private var photo: PhotosPickerItem?
    @State private var pickingPhoto = false
    @State private var pickingFile = false
    @State private var editor: LogoEditorModel?
    @State private var confirmingRemove = false
    /// "Couldn't Use That Image": the picked or saved image can't be read.
    @State private var imageFailed = false
    /// A picked image is being brought in: Add shows a spinner and can't be tapped twice.
    @State private var importing = false
    @State private var removeFailed = false

    var body: some View {
        Card {
            CardRow(minHeight: 76) {
                tile
                VStack(alignment: .leading, spacing: 2) {
                    Text("Logo").font(.subheadline.weight(.semibold))
                    Text("Shown at the top of every PDF")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer(minLength: 4)
                if settings.hasLogo {
                    Button("Adjust", action: adjust)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.accent)
                    Button("Remove") { confirmingRemove = true }
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.danger)
                        .confirmDestructive(
                            "Remove Logo",
                            isPresented: $confirmingRemove,
                            message: "Your logo comes off every PDF. Your business name stays at the top.",
                        ) {
                            $removeFailed.attempt { try settings.removeLogo(in: context) }
                        }
                } else if importing {
                    ProgressView()
                        .accessibilityLabel(Text("Adding logo"))
                } else {
                    Menu {
                        Button("Choose from Photos", systemImage: "photo") { pickingPhoto = true }
                        Button("Choose a File", systemImage: "folder") { pickingFile = true }
                    } label: {
                        Text("Add").fontWeight(.semibold).foregroundStyle(Theme.accent)
                    }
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
