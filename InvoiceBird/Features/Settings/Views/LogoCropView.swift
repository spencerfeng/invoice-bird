import InvoiceKit
import SwiftUI

/// Adjust logo (board LogoCrop): Reset above the image once something has changed and a crop frame drawn as in
/// the Photos crop screen, the image on a checkerboard, the logo "On your invoice", and the
/// Remove background and Auto trim switches. Remove background is Premium: on the free plan it shows ★ Premium and
/// turning it on opens the Premium screen. ✕ / ✓; follows light and dark.
struct LogoCropView: View {
    @Bindable var model: LogoEditorModel
    let settings: BusinessProfile
    /// The number the next invoice gets, for the header preview.
    let nextNumber: String
    @Environment(\.dismiss) private var dismiss
    @State private var saving = false
    @State private var saveFailed = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                resetButton
                CropArea(image: model.canvasImage, crop: $model.edit.crop)
                    .frame(maxHeight: .infinity)
                    .padding(.bottom, 14)
                invoicePreview
                controls
            }
            .padding(.horizontal, 16)
            .background(Theme.background)
            .navigationTitle("Adjust logo")
            .navigationBarTitleDisplayMode(.inline)
            .sheetActions(canConfirm: model.preview != nil && !saving, onCancel: { dismiss() }, onConfirm: save)
        }
        .saveFailedAlert(isPresented: $saveFailed)
        .sheet(isPresented: $model.asksForPremium, onDismiss: model.premiumScreenClosed) {
            PremiumSheet(offersTemplateChoice: false)
        }
        .onChange(of: model.isPremium) { model.premiumArrived() }
    }

    /// Reset, as in the Photos crop screen: a capsule centred above the image, there only once something has
    /// changed. Its row keeps its height, so the image doesn't move when it appears.
    private var resetButton: some View {
        ZStack {
            if model.canReset {
                Button("Reset", systemImage: "arrow.counterclockwise") { model.reset() }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 36)
                    .background(Theme.card, in: .capsule)
                    .overlay { Capsule().strokeBorder(Theme.line, lineWidth: 1) }
                    .contentShape(.capsule)
                    .buttonStyle(.plain)
                    .transition(.opacity)
            }
        }
        .frame(minHeight: 44)
        .animation(.easeOut(duration: 0.2), value: model.canReset)
    }

    /// The logo as it will sit in the invoice's header, with the business's own title and next number.
    private var invoicePreview: some View {
        let title = CountryTax(countryCode: settings.countryCode)
            .documentTitle(registered: !settings.notRegistered)
            .uppercased()
        return VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "On your invoice"))
            HStack {
                if let image = model.previewImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 140, maxHeight: 40, alignment: .leading)
                        .accessibilityLabel(Text("Your logo"))
                } else {
                    Text(verbatim: settings.name).font(.subheadline.bold())
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(verbatim: title).font(.caption.weight(.heavy)).tracking(1)
                    Text(verbatim: nextNumber).font(.caption2).foregroundStyle(.gray)
                }
                .accessibilityHidden(true)
            }
            .foregroundStyle(.black)
            .padding(.horizontal, 22)
            .frame(minHeight: 68)
            .background(.white, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.line, lineWidth: 1) }
        }
    }

    /// The two switches, in a card like the Settings rows.
    private var controls: some View {
        Card {
            CardRow(minHeight: 50) {
                Toggle(isOn: removesBackground) {
                    HStack(spacing: 8) {
                        Text("Remove background")
                        if model.removingBackgroundNeedsPremium {
                            PremiumTag()
                        }
                    }
                }
            }
            CardDivider()
            CardRow(minHeight: 50) {
                Toggle("Auto trim", isOn: $model.edit.autoTrims)
            }
        }
        .toggleStyle(.switch)
        .tint(Theme.accent)
        .padding(.top, 10)
        .padding(.bottom, 18)
    }

    /// The switch, through the model: on the free plan turning it on opens the Premium screen instead.
    private var removesBackground: Binding<Bool> {
        Binding {
            model.edit.removesBackground
        } set: { on in
            model.setRemovesBackground(on)
        }
    }

    private func save() {
        saving = true
        Task {
            do {
                try await model.save()
                dismiss()
            } catch {
                saveFailed = true
            }
            saving = false
        }
    }
}

/// The image fitted on a checkerboard (showing transparency) with a crop frame drawn as in the Photos crop
/// screen: corner brackets just outside a thin white border, the outside dimmed, and a rule-of-thirds grid
/// while dragging. Drag a corner or an edge to crop. The crop is kept as a share of the image. VoiceOver crops a
/// side at a time.
private struct CropArea: View {
    let image: UIImage?
    @Binding var crop: LogoCrop
    /// The drag under way: what's dragged and how far. Gesture state, so iOS clears it if a drag is interrupted
    /// (a call, a system gesture) and the frame never sticks. Let go, the moved crop is written to `crop`, so the
    /// preview redraws once.
    @GestureState private var drag: CropDrag?

    /// Room around the image for the corner brackets, which sit just outside the crop.
    private static let inset: CGFloat = 16

    var body: some View {
        GeometryReader { geometry in
            if let image {
                let fitted = Self.fit(
                    image.size,
                    in: CGSize(
                        width: max(0, geometry.size.width - 2 * Self.inset),
                        height: max(0, geometry.size.height - 2 * Self.inset),
                    ),
                )
                ZStack(alignment: .topLeading) {
                    Checkerboard()
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: fitted.width, height: fitted.height)
                    frame(in: fitted)
                }
                .frame(width: fitted.width, height: fitted.height)
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
        }
        .frame(minHeight: 120)
        .accessibilityElement()
        .accessibilityLabel(Text("Crop area"))
        .accessibilityValue(Text(verbatim: cropDescription))
        .accessibilityHint(Text("Use the actions to crop a side, or show the whole image."))
        .accessibilityAction(named: Text("Crop more from the top")) { crop = crop.trimming(.top) }
        .accessibilityAction(named: Text("Crop more from the bottom")) { crop = crop.trimming(.bottom) }
        .accessibilityAction(named: Text("Crop more from the left")) { crop = crop.trimming(.leading) }
        .accessibilityAction(named: Text("Crop more from the right")) { crop = crop.trimming(.trailing) }
        .accessibilityAction(named: Text("Show the whole image")) { crop = LogoEdit.initial.crop }
    }

    /// "Showing 75% by 40% of the image".
    private var cropDescription: String {
        let width = Int((crop.width * 100).rounded())
        let height = Int((crop.height * 100).rounded())
        return String(localized: "Showing \(width)% by \(height)% of the image")
    }

    private func frame(in size: CGSize) -> some View {
        let shown = drag?.moved(crop) ?? crop
        let rect = CGRect(
            x: shown.x * size.width,
            y: shown.y * size.height,
            width: shown.width * size.width,
            height: shown.height * size.height,
        )
        // A corner's touch area: 44 pt, smaller on a crop too small for four of them, so they never overlap.
        let corner = min(44, rect.width / 2, rect.height / 2)
        return ZStack(alignment: .topLeading) {
            // Dim what's outside the crop.
            Path { path in
                path.addRect(CGRect(origin: .zero, size: size))
                path.addRect(rect)
            }
            .fill(Color.black.opacity(0.45), style: FillStyle(eoFill: true))
            Rectangle()
                .strokeBorder(.white, lineWidth: 1)
                .frame(width: rect.width, height: rect.height)
                .offset(x: rect.minX, y: rect.minY)
            if drag != nil {
                ThirdsGrid()
                    .frame(width: rect.width, height: rect.height)
                    .offset(x: rect.minX, y: rect.minY)
                    .allowsHitTesting(false)
            }
            // Edges run up to the corners' touch areas, which sit on top, so there's no dead zone between them.
            ForEach(CropSide.allCases, id: \.self) { side in
                Color.clear
                    .frame(
                        width: side.isVertical ? 44 : max(0, rect.width - corner),
                        height: side.isVertical ? max(0, rect.height - corner) : 44,
                    )
                    .contentShape(.rect)
                    .position(side.point(in: rect))
                    .highPriorityGesture(dragGesture(.side(side), in: size))
            }
            ForEach(CropCorner.allCases, id: \.self) { handle in
                CornerBracket(corner: handle, touchSize: corner)
                    .position(handle.point(in: rect))
                    .highPriorityGesture(dragGesture(.corner(handle), in: size))
            }
        }
    }

    private func dragGesture(_ handle: CropDrag.Handle, in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .updating($drag) { value, state, _ in
                state = CropDrag(handle: handle, share: Self.share(value.translation, of: size))
            }
            .onEnded { value in
                crop = CropDrag(handle: handle, share: Self.share(value.translation, of: size)).moved(crop)
            }
    }

    private static func share(_ translation: CGSize, of size: CGSize) -> CGSize {
        guard size.width > 0, size.height > 0 else { return .zero }
        return CGSize(width: translation.width / size.width, height: translation.height / size.height)
    }

    private static func fit(_ image: CGSize, in area: CGSize) -> CGSize {
        guard image.width > 0, image.height > 0, area.width > 0, area.height > 0 else { return .zero }
        let scale = min(area.width / image.width, area.height / image.height)
        return CGSize(width: image.width * scale, height: image.height * scale)
    }
}

/// A corner or edge being dragged, and how far as a share of the image.
private struct CropDrag {
    enum Handle {
        case corner(CropCorner)
        case side(CropSide)
    }

    let handle: Handle
    let share: CGSize

    /// `crop` with this drag applied: from where the crop was, so a Reset during a drag still wins once it ends.
    func moved(_ crop: LogoCrop) -> LogoCrop {
        switch handle {
        case let .corner(corner): crop.moving(corner, by: share)
        case let .side(side): crop.moving(side, by: share)
        }
    }
}

private extension CropCorner {
    func point(in rect: CGRect) -> CGPoint {
        switch self {
        case .topLeading: CGPoint(x: rect.minX, y: rect.minY)
        case .topTrailing: CGPoint(x: rect.maxX, y: rect.minY)
        case .bottomLeading: CGPoint(x: rect.minX, y: rect.maxY)
        case .bottomTrailing: CGPoint(x: rect.maxX, y: rect.maxY)
        }
    }
}

private extension CropSide {
    var isVertical: Bool {
        self == .leading || self == .trailing
    }

    /// The middle of this side of `rect`, where its touch area sits.
    func point(in rect: CGRect) -> CGPoint {
        switch self {
        case .top: CGPoint(x: rect.midX, y: rect.minY)
        case .bottom: CGPoint(x: rect.midX, y: rect.maxY)
        case .leading: CGPoint(x: rect.minX, y: rect.midY)
        case .trailing: CGPoint(x: rect.maxX, y: rect.midY)
        }
    }
}

/// A Photos-style corner: a thick L just outside the crop's corner, and a 44 pt touch area centred on the corner.
private struct CornerBracket: View {
    let corner: CropCorner
    /// The touch area, centred on the corner: 44 pt unless the crop is small.
    var touchSize: CGFloat = 44

    var body: some View {
        Path { path in
            let length: CGFloat = 20
            let thickness: CGFloat = 3
            // The L's inner edge lines up with the crop's border.
            let flipX: CGFloat = corner == .topTrailing || corner == .bottomTrailing ? -1 : 1
            let flipY: CGFloat = corner == .bottomLeading || corner == .bottomTrailing ? -1 : 1
            let cornerX = 22 - flipX * thickness / 2
            let cornerY = 22 - flipY * thickness / 2
            path.move(to: CGPoint(x: cornerX + flipX * length, y: cornerY))
            path.addLine(to: CGPoint(x: cornerX, y: cornerY))
            path.addLine(to: CGPoint(x: cornerX, y: cornerY + flipY * length))
        }
        // In the text colour: they sit just outside the crop, on the page, so they need the page's contrast
        // (Photos can use white because its editor is always dark).
        .stroke(.primary, style: StrokeStyle(lineWidth: 3, lineCap: .butt, lineJoin: .miter))
        .frame(width: 44, height: 44)
        .frame(width: touchSize, height: touchSize)
        .contentShape(.rect)
    }
}

/// The rule-of-thirds lines shown while the crop is dragged, as in Photos.
private struct ThirdsGrid: View {
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                for third in [1.0 / 3, 2.0 / 3] {
                    path.move(to: CGPoint(x: geometry.size.width * third, y: 0))
                    path.addLine(to: CGPoint(x: geometry.size.width * third, y: geometry.size.height))
                    path.move(to: CGPoint(x: 0, y: geometry.size.height * third))
                    path.addLine(to: CGPoint(x: geometry.size.width, y: geometry.size.height * third))
                }
            }
            .stroke(.white.opacity(0.6), lineWidth: 0.5)
        }
    }
}

/// Grey and white squares behind the image, so transparency shows.
private struct Checkerboard: View {
    var body: some View {
        Canvas { context, size in
            let square: CGFloat = 12
            for row in 0 ... Int(size.height / square) {
                for column in 0 ... Int(size.width / square) where (row + column).isMultiple(of: 2) {
                    let rect = CGRect(
                        x: CGFloat(column) * square,
                        y: CGFloat(row) * square,
                        width: square,
                        height: square,
                    )
                    context.fill(Path(rect), with: .color(Color(white: 0.82)))
                }
            }
        }
        // Light in dark mode too, as on the board, so a dark logo stays readable.
        .background(Color.white)
    }
}

#if DEBUG
    @MainActor private func previewLogoCrop(isPremium: Bool? = nil) -> some View {
        let context = AppModelContainer.preview.mainContext
        let profile = (try? BusinessProfile.current(in: context)) ?? BusinessProfile(name: "Preview")
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let logo = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 300), format: format).pngData { image in
            UIColor.white.setFill()
            image.fill(CGRect(x: 0, y: 0, width: 600, height: 300))
            UIColor(Theme.accent).setFill()
            image.fill(CGRect(x: 120, y: 100, width: 100, height: 100))
        }
        let model = LogoEditorModel(image: logo, settings: profile, context: context, isPremium: isPremium)
        return LogoCropView(model: model, settings: profile, nextNumber: "INV-0042")
    }

    #Preview("Adjust logo") {
        previewLogoCrop()
    }

    #Preview("Adjust logo, dark") {
        previewLogoCrop()
            .preferredColorScheme(.dark)
    }

    #Preview("Adjust logo, free plan") {
        previewLogoCrop(isPremium: false)
    }

    #Preview("Adjust logo, free plan, dark") {
        previewLogoCrop(isPremium: false)
            .preferredColorScheme(.dark)
    }
#endif
