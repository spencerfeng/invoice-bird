import Foundation
import SwiftData

/// The first version of the store. Every later change adds a new version and a stage in
/// ``InvoiceBirdMigrationPlan``, so existing users' data always migrates.
///
/// CloudKit rules apply from day one, even though only Premium users sync: every property is optional or
/// has a default, every relationship is optional with an explicit inverse, and nothing is unique.
///
/// `@Model` needs defaults written in full (`Date.now`, `PaperSize.a4`), which SwiftLint calls a redundant type
/// annotation, so those lines carry `swiftlint:disable:this redundant_type_annotation`.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [BusinessProfile.self, Client.self, Invoice.self, LineItem.self, TaxRate.self]
    }
}

enum InvoiceBirdMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self]
    }

    static var stages: [MigrationStage] {
        []
    }
}
