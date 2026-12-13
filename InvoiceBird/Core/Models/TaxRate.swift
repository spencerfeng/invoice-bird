import Foundation
import InvoiceKit
import SwiftData

extension SchemaV1 {
    /// One of the user's own tax rates. The app never supplies or suggests a rate.
    @Model
    final class TaxRate {
        var name: String = ""
        var percent: Decimal = 0
        /// The optional second part of a two-part rate (Canada's PST or QST, India's SGST).
        var secondPart: TaxComponent?
        var isArchived: Bool = false
        var createdAt: Date = Date.now // swiftlint:disable:this redundant_type_annotation

        @Relationship(deleteRule: .nullify, inverse: \LineItem.taxRate)
        var lineItems: [LineItem]? = []
        /// The inverse of `BusinessProfile.defaultTaxRate`, which CloudKit requires.
        @Relationship(deleteRule: .nullify, inverse: \BusinessProfile.defaultTaxRate)
        var defaultFor: [BusinessProfile]? = []

        init(name: String, percent: Decimal) {
            self.name = name
            self.percent = percent
        }

        /// The rate as InvoiceKit calculates with it: one part, or two charged together.
        var parts: TaxRateParts {
            var components = [TaxComponent(name: name, percent: percent)]
            if let secondPart {
                components.append(secondPart)
            }
            return TaxRateParts(components: components)
        }
    }
}

typealias TaxRate = SchemaV1.TaxRate

extension TaxRate {
    /// A rate from InvoiceKit's parts: the first part is the rate itself, a second part (PST, QST, SGST) is kept
    /// as its second part. A third part has nowhere to go: setup and Settings only ever make two.
    convenience init(_ parts: TaxRateParts) {
        let first = parts.components.first
        self.init(name: first?.name ?? "", percent: first?.percent ?? 0)
        secondPart = parts.components.dropFirst().first
    }

    enum Removal: Equatable {
        case deleted
        case archived
    }

    /// Deletes the rate if no line uses it. Otherwise archives it: it leaves the picker but every invoice that
    /// uses it keeps it. Either way it stops being the default, so Settings asks for a new one. Saved at once.
    func remove(from context: ModelContext) throws -> Removal {
        for profile in defaultFor ?? [] {
            profile.defaultTaxRate = nil
        }
        let removal: Removal
        if (lineItems ?? []).isEmpty {
            context.delete(self)
            removal = .deleted
        } else {
            isArchived = true
            removal = .archived
        }
        try context.save()
        return removal
    }
}
