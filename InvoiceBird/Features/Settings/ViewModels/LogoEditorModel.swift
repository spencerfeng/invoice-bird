import Foundation
import Observation
import SwiftData
import UIKit

/// Adjust logo (board LogoCrop): the crop and the two switches over the original image, with the logo as it
/// will print. The work runs off the main thread and only the latest change is shown. ✓ keeps the original
/// (already at most 2400 pixels) and the crop, so it can be adjusted again, and the processed logo. Remove
/// background is Premium (decided with Spencer, 2026-12-19): the free plan starts with it off and can't turn it on,
/// but a logo saved with it on keeps it.
@Observable
@MainActor
final class LogoEditorModel: Identifiable {
    /// The crop and switches; the preview follows each change.
    var edit: LogoEdit {
        didSet {
            if edit != oldValue {
                redraw(canvasToo: edit.removesBackground != oldValue.removesBackground)
            }
        }
    }

    /// The logo as it will print. Nil until it's drawn, or if it can't be made.
    private(set) var preview: Data?
    /// The settings `preview` was drawn for: ✓ uses it only if they're the ones being saved.
    private var previewEdit: LogoEdit?
    private(set) var previewImage: UIImage?
    /// What the crop area shows: the whole image, its background removed while that's on, never trimmed.
    private(set) var canvasImage: UIImage?
    /// Whether the crop area's image has its background removed.
    private(set) var canvasIsCleared = false
    /// A crop-area redraw still owed: a newer change cancels the redraw in flight, so this carries it over.
    private var canvasOwed = false

    /// Live: a purchase made while the sheet is open allows Remove background at once. Tests fix it.
    var isPremium: Bool {
        premiumOverride ?? Plan.isPremium
    }

    /// Fixed by tests; nil follows ``Plan/isPremium``.
    @ObservationIgnored var premiumOverride: Bool?
    /// The Premium screen is showing: Remove background was turned on on the free plan.
    var asksForPremium = false
    /// Remove background was asked for: it turns on if Premium arrives while the screen that asked is open.
    private var wantsBackgroundRemoved = false
    /// Whether Remove background was on when the sheet opened: on the free plan Reset keeps a saved one.
    private let openedRemovingBackground: Bool
    private let original: Data
    private let settings: BusinessProfile
    private let context: ModelContext
    private var redrawing: Task<Void, Never>?

    /// `image` is already imported (`LogoProcessor.importImage`); `edit` is where it starts, by default the plan's
    /// start.
    init(
        image: Data,
        edit: LogoEdit? = nil,
        settings: BusinessProfile,
        context: ModelContext,
        isPremium: Bool? = nil,
    ) {
        original = image
        premiumOverride = isPremium
        let opening = edit ?? .starting(isPremium: isPremium ?? Plan.isPremium)
        self.edit = opening
        openedRemovingBackground = opening.removesBackground
        self.settings = settings
        self.context = context
        canvasImage = UIImage(data: image)
        redraw(canvasToo: true)
    }

    /// A newly picked image: brought in at most 2400 pixels, off the main thread.
    static func importing(
        _ data: Data,
        settings: BusinessProfile,
        context: ModelContext,
        isPremium: Bool? = nil,
    ) async throws -> LogoEditorModel {
        let imported = try await Task.detached(priority: .userInitiated) {
            try LogoProcessor.importImage(data)
        }.value
        return LogoEditorModel(image: imported, settings: settings, context: context, isPremium: isPremium)
    }

    /// Adjust: the saved logo with its crop and switches; nil when there's no original to adjust.
    static func adjusting(
        _ settings: BusinessProfile,
        context: ModelContext,
        isPremium: Bool? = nil,
    ) -> LogoEditorModel? {
        guard let original = settings.logoOriginalData, UIImage(data: original) != nil else { return nil }
        let edit = LogoEdit(
            crop: settings.logoCrop ?? LogoEdit.initial.crop,
            removesBackground: settings.logoRemovesBackground,
            autoTrims: settings.logoAutoTrims,
        )
        return LogoEditorModel(image: original, edit: edit, settings: settings, context: context, isPremium: isPremium)
    }

    /// Reset is on only when there's something to reset: a crop, or a switch moved from where Reset goes.
    var canReset: Bool {
        edit != resetPoint
    }

    func reset() {
        edit = resetPoint
    }

    /// The plan's start; on the free plan a background removal saved on Premium is kept, never lost to Reset.
    private var resetPoint: LogoEdit {
        var start = LogoEdit.starting(isPremium: isPremium)
        start.removesBackground = start.removesBackground || openedRemovingBackground
        return start
    }

    /// The free plan: the switch shows ★ Premium, and turning it on opens the Premium screen.
    var removingBackgroundNeedsPremium: Bool {
        !isPremium
    }

    /// The switch. Turning it on on the free plan changes nothing and opens the Premium screen (returning false);
    /// turning it off is always allowed.
    @discardableResult
    func setRemovesBackground(_ on: Bool) -> Bool {
        guard !on || isPremium else {
            wantsBackgroundRemoved = true
            asksForPremium = true
            return false
        }
        edit.removesBackground = on
        return true
    }

    /// Premium has arrived: if it was bought to remove the background, it's turned on.
    func premiumArrived() {
        guard isPremium, wantsBackgroundRemoved else { return }
        wantsBackgroundRemoved = false
        edit.removesBackground = true
    }

    /// The Premium screen has closed: without a purchase, the request is forgotten, so a later restore doesn't
    /// turn the switch on by itself.
    func premiumScreenClosed() {
        if !isPremium {
            wantsBackgroundRemoved = false
        }
    }

    /// Waits for the latest redraw (for tests, and for ✓).
    func settled() async {
        await redrawing?.value
    }

    /// ✓: the original, the crop, the switches and the logo as drawn for them.
    func save() async throws {
        await settled()
        let edit = edit
        // The preview only if it was drawn for exactly these settings; a change made while ✓ waited is drawn now.
        let processed: Data = if let preview, previewEdit == edit {
            preview
        } else {
            try await Self.process(original, edit)
        }
        settings.logoOriginalData = original
        settings.logoCrop = edit.crop
        settings.logoRemovesBackground = edit.removesBackground
        settings.logoAutoTrims = edit.autoTrims
        settings.logoProcessedData = processed
        try context.saveOrRollback()
    }

    private func redraw(canvasToo: Bool) {
        redrawing?.cancel()
        canvasOwed = canvasOwed || canvasToo
        let canvasToo = canvasOwed
        let edit = edit
        let original = original
        redrawing = Task {
            let logo = try? await Self.process(original, edit)
            // A newer change has taken over: don't start the crop area's pass for this one.
            guard !Task.isCancelled else { return }
            let whole = LogoEdit(
                crop: LogoEdit.initial.crop,
                removesBackground: edit.removesBackground,
                autoTrims: false,
            )
            let canvas = canvasToo ? try? await Self.process(original, whole) : nil
            guard !Task.isCancelled, edit == self.edit else { return }
            preview = logo
            previewEdit = edit
            previewImage = logo.flatMap(UIImage.init(data:))
            if canvasToo, let canvas {
                canvasImage = UIImage(data: canvas)
                canvasIsCleared = edit.removesBackground
                canvasOwed = false
            }
        }
    }

    private nonisolated static func process(_ image: Data, _ edit: LogoEdit) async throws -> Data {
        try await Task.detached(priority: .userInitiated) {
            try LogoProcessor.process(image, edit: edit)
        }.value
    }
}
