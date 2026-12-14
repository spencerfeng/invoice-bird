import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Every template with a wide logo, a square logo and no logo, and a very light accent colour (BUILD_PLAN,
/// Phase 9 tests), compared with recorded reference images.
@MainActor
struct PDFTemplateSnapshotTests {
    private let fixtures = PDFFixtures.self

    enum Logo: String, CaseIterable, Sendable {
        case wide, square, none
    }

    nonisolated static let cases: [(InvoiceTemplate, Logo)] = InvoiceTemplate.allCases.flatMap { template in
        Logo.allCases.map { (template, $0) }
    }

    @Test(arguments: cases)
    func `each template keeps its look with any logo`(template: InvoiceTemplate, logo: Logo) throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        invoice.templateID = template.id
        profile.accentColor = "#0F766E"
        profile.logoProcessedData = switch logo {
        case .wide: TestLogo.wide
        case .square: TestLogo.square
        case .none: nil
        }
        let document = try InvoiceDocument(
            invoice: invoice, settings: profile, calendar: sydney, locale: fixtures.australia, isPremium: true,
        )
        try PDFSnapshot.expectMatch(document, named: "\(template.id)-\(logo.rawValue)")
    }

    @Test func `a very light accent is darkened enough to read`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        invoice.templateID = InvoiceTemplate.modern.id
        profile.accentColor = "#FFE066"
        let document = try InvoiceDocument(
            invoice: invoice, settings: profile, calendar: sydney, locale: fixtures.australia, isPremium: true,
        )
        #expect(document.accent.contrastOnWhite >= 3)
        try PDFSnapshot.expectMatch(document, named: "modern-light-accent")
    }

    @Test func `the image comparison notices a real change and ignores none`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        let classic = try InvoicePDF.render(InvoiceDocument(invoice: invoice, settings: profile, isPremium: true))
        invoice.templateID = InvoiceTemplate.bold.id
        let bold = try InvoicePDF.render(InvoiceDocument(invoice: invoice, settings: profile, isPremium: true))
        let first = try #require(PDFSnapshotRaster.png(classic))
        let again = try #require(PDFSnapshotRaster.png(classic))
        let other = try #require(PDFSnapshotRaster.png(bold))

        #expect(PDFSnapshot.changedShare(first, again) == 0)
        #expect((PDFSnapshot.changedShare(first, other) ?? 0) > PDFSnapshot.tolerance)
    }
}
