import Foundation
@testable import Invoice_Bird
import SwiftData
import Testing
import UIKit

/// The Adjust logo sheet (board LogoCrop) and the Logo row: add, adjust again, remove. Remove background is
/// Premium; the tests that don't say otherwise are on Premium.
@MainActor
struct LogoEditorModelTests {
    /// A white 400 × 200 image with a red block: a logo on a plain background.
    private var original: Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 400, height: 200), format: format).pngData { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 400, height: 200))
            UIColor.systemRed.setFill()
            context.fill(CGRect(x: 150, y: 50, width: 100, height: 100))
        }
    }

    /// The top-left pixel's alpha: 0 once a plain background is cleared.
    private func cornerAlpha(_ image: UIImage?) throws -> UInt8 {
        let cgImage = try #require(image?.cgImage)
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = try #require(CGContext(
            data: &pixel,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
        ))
        let height = CGFloat(cgImage.height)
        context.draw(cgImage, in: CGRect(x: 0, y: 1 - height, width: CGFloat(cgImage.width), height: height))
        return pixel[3]
    }

    private func size(_ data: Data?) throws -> CGSize {
        let image = try #require(data.flatMap(UIImage.init(data:))?.cgImage)
        return CGSize(width: image.width, height: image.height)
    }

    @Test func `a new logo starts whole with both switches on, and ✓ keeps the original and the crop`() async throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        store.mainContext.insert(profile)
        let editor = try await LogoEditorModel.importing(
            original,
            settings: profile,
            context: store.mainContext,
            isPremium: true,
        )
        await editor.settled()

        #expect(editor.edit == .initial)
        #expect(try size(editor.preview) == CGSize(width: 100, height: 100), "background removed and trimmed")

        editor.edit.crop = LogoCrop(x: 0.25, y: 0, width: 0.5, height: 1)
        editor.edit.autoTrims = false
        editor.edit.removesBackground = false
        await editor.settled()
        #expect(try size(editor.preview) == CGSize(width: 200, height: 200))

        try await editor.save()
        #expect(try size(profile.logoOriginalData) == CGSize(width: 400, height: 200))
        #expect(profile.logoCrop == LogoCrop(x: 0.25, y: 0, width: 0.5, height: 1))
        #expect(profile.logoAutoTrims == false)
        #expect(profile.logoRemovesBackground == false)
        #expect(try size(profile.logoProcessedData) == CGSize(width: 200, height: 200))
        #expect(store.mainContext.hasChanges == false)
    }

    @Test func `adjusting again reopens the saved crop and switches, and Reset starts again`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        store.mainContext.insert(profile)
        profile.logoOriginalData = original
        profile.logoCrop = LogoCrop(x: 0.25, y: 0, width: 0.5, height: 1)
        profile.logoAutoTrims = false

        let editor = try #require(LogoEditorModel.adjusting(profile, context: store.mainContext, isPremium: true))
        #expect(editor.edit.crop == LogoCrop(x: 0.25, y: 0, width: 0.5, height: 1))
        #expect(editor.edit.autoTrims == false)
        #expect(editor.edit.removesBackground)

        #expect(editor.canReset)
        editor.reset()
        #expect(editor.edit == .initial)
        #expect(editor.canReset == false, "nothing left to reset")
    }

    @Test func `removing the logo clears it, its crop and the processed image`() async throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        store.mainContext.insert(profile)
        let editor = LogoEditorModel(image: original, settings: profile, context: store.mainContext, isPremium: true)
        try await editor.save()
        #expect(profile.hasLogo)

        try profile.removeLogo(in: store.mainContext)
        #expect(profile.hasLogo == false)
        #expect(profile.logoOriginalData == nil)
        #expect(profile.logoCrop == nil)
        #expect(profile.logoProcessedData == nil)
        #expect(store.mainContext.hasChanges == false)
    }

    @Test func `the crop area shows the whole image, with its background removed while that's on`() async throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        store.mainContext.insert(profile)
        let editor = LogoEditorModel(image: original, settings: profile, context: store.mainContext, isPremium: true)
        await editor.settled()

        let removed = try #require(editor.canvasImage?.cgImage)
        #expect(CGSize(width: removed.width, height: removed.height) == CGSize(width: 400, height: 200))
        #expect(try cornerAlpha(editor.canvasImage) == 0, "the background is cleared")

        editor.edit.removesBackground = false
        editor.edit.crop = LogoCrop(x: 0.5, y: 0.5, width: 0.5, height: 0.5)
        await editor.settled()
        let whole = try #require(editor.canvasImage?.cgImage)
        #expect(
            CGSize(width: whole.width, height: whole.height) == CGSize(width: 400, height: 200),
            "never cropped or trimmed",
        )
        #expect(try cornerAlpha(editor.canvasImage) == 255, "the background is kept while that's off")
    }

    @Test func `only the latest change is drawn`() async throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        store.mainContext.insert(profile)
        let editor = LogoEditorModel(image: original, settings: profile, context: store.mainContext, isPremium: true)
        editor.edit.autoTrims = false
        editor.edit.removesBackground = false
        editor.edit.crop = LogoCrop(x: 0, y: 0, width: 0.5, height: 0.5)
        await editor.settled()
        #expect(try size(editor.preview) == CGSize(width: 200, height: 100))
    }

    @Test func `a change straight after opening still clears the crop area's background`() async throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        store.mainContext.insert(profile)
        let editor = LogoEditorModel(image: original, settings: profile, context: store.mainContext, isPremium: true)
        editor.edit.crop = LogoCrop(x: 0.1, y: 0.1, width: 0.8, height: 0.8)
        await editor.settled()
        #expect(try cornerAlpha(editor.canvasImage) == 0)
        #expect(editor.canvasIsCleared)
    }

    @Test func `a change made while ✓ is saving is what gets saved`() async throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        store.mainContext.insert(profile)
        let editor = LogoEditorModel(image: original, settings: profile, context: store.mainContext, isPremium: true)
        await editor.settled()

        editor.edit.autoTrims = false // a redraw is now running
        let saving = Task { try await editor.save() }
        await Task.yield() // ✓ is waiting on that redraw
        editor.edit = LogoEdit(
            crop: LogoCrop(x: 0, y: 0, width: 0.5, height: 1),
            removesBackground: false,
            autoTrims: false,
        )
        try await saving.value

        #expect(profile.logoCrop == LogoCrop(x: 0, y: 0, width: 0.5, height: 1))
        #expect(try size(profile.logoProcessedData) == CGSize(width: 200, height: 200), "drawn for the saved crop")
    }

    // MARK: Remove background is Premium

    private func business(in store: ModelContainer) -> BusinessProfile {
        let profile = BusinessProfile(name: "Feng Design")
        store.mainContext.insert(profile)
        return profile
    }

    @Test func `on the free plan a new logo starts with Remove background off, and turning it on asks for Premium`(
    ) async throws {
        let store = try emptyStore()
        let editor = try await LogoEditorModel.importing(
            original,
            settings: business(in: store),
            context: store.mainContext,
            isPremium: false,
        )

        #expect(editor.edit.removesBackground == false)
        #expect(editor.edit.autoTrims, "Auto trim stays free")
        #expect(editor.removingBackgroundNeedsPremium)
        #expect(editor.canReset == false, "this is where the free plan starts")
        #expect(editor.setRemovesBackground(true) == false, "asks for Premium")
        #expect(editor.edit.removesBackground == false)
    }

    @Test func `on the free plan a logo saved with its background removed keeps it, Reset included`() throws {
        let store = try emptyStore()
        let profile = business(in: store)
        profile.logoOriginalData = original
        profile.logoRemovesBackground = true
        profile.logoAutoTrims = true
        let editor = try #require(LogoEditorModel.adjusting(profile, context: store.mainContext, isPremium: false))

        #expect(editor.edit.removesBackground, "what was made on Premium is kept")
        #expect(editor.canReset == false, "nothing has changed")
        #expect(editor.setRemovesBackground(false))
        #expect(editor.edit.removesBackground == false)
        #expect(editor.setRemovesBackground(true) == false, "turning it back on needs Premium")
        #expect(editor.edit.removesBackground == false)

        editor.edit.crop = LogoCrop(x: 0.25, y: 0, width: 0.5, height: 1)
        editor.reset()
        #expect(editor.edit.crop == LogoEdit.initial.crop)
        #expect(editor.edit.removesBackground, "Reset brings back what was saved, never losing it")
        #expect(editor.canReset == false)
    }

    @Test func `on Premium Remove background turns on and off freely`() throws {
        let store = try emptyStore()
        let editor = LogoEditorModel(
            image: original,
            settings: business(in: store),
            context: store.mainContext,
            isPremium: true,
        )
        #expect(editor.removingBackgroundNeedsPremium == false)
        #expect(editor.setRemovesBackground(false))
        #expect(editor.edit.removesBackground == false)
        #expect(editor.setRemovesBackground(true))
        #expect(editor.edit.removesBackground)
    }

    @Test func `asking for Remove background opens Premium; bought there it turns on, closed without buying it doesn't`(
    ) throws {
        let store = try emptyStore()
        let bought = LogoEditorModel(
            image: original,
            settings: business(in: store),
            context: store.mainContext,
            isPremium: false,
        )
        bought.setRemovesBackground(true)
        #expect(bought.asksForPremium)
        bought.premiumOverride = true
        bought.premiumArrived()
        #expect(bought.edit.removesBackground)

        let closed = LogoEditorModel(
            image: original,
            settings: business(in: store),
            context: store.mainContext,
            isPremium: false,
        )
        closed.setRemovesBackground(true)
        closed.asksForPremium = false
        closed.premiumScreenClosed()
        closed.premiumOverride = true
        closed.premiumArrived()
        #expect(closed.edit.removesBackground == false, "Premium arriving later, say a restore, asks again")
    }
}
