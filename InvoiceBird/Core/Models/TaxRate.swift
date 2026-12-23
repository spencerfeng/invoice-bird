import Foundation
import InvoiceKit
import SwiftData

extension SchemaV2 {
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

typealias TaxRate = SchemaV2.TaxRate

extension TaxRate {
    /// Deleted, saved or not (or never inserted). Reading anything else on it then can crash, so unsaved picks check
    /// this first.
    var isGone: Bool {
        isDeleted || modelContext == nil
    }

    /// A rate from InvoiceKit's parts: the first part is the rate, a second (PST, QST, SGST) its second part. Setup and
    /// Settings never make a third.
    convenience init(_ parts: TaxRateParts) {
        let first = parts.components.first
        self.init(name: first?.name ?? "", percent: first?.percent ?? 0)
        secondPart = parts.components.dropFirst().first
    }

    enum Removal: Equatable {
        case deleted
        case archived
    }

    /// Deletes the rate if unused, else archives it: it leaves the picker, invoices keep it. Either way it stops being
    /// the default. Saves at once.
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

extension TaxRateParts {
    /// What each part charges, to tell a changed rate from a renamed one.
    var percents: [Decimal] {
        components.map(\.percent)
    }
}

extension TaxRate? {
    /// The picked rate, or nil (no tax) once it has been deleted.
    var unlessGone: TaxRate? {
        flatMap { $0.isGone ? nil : $0 }
    }
}
