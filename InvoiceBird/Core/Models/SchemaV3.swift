import SwiftData

/// The current store version: ``SchemaV2`` plus ``SavedItem``, its link from `TaxRate` and
/// `BusinessProfile.autosavesItems` (2026-12-23). Its models are in their own files.
///
/// Never change it in place once a build with it is installed anywhere: freeze a copy as SchemaV2 is, and add a version
/// and a stage to ``InvoiceBirdMigrationPlan``.
///
/// CloudKit rules: every property optional or defaulted, every relationship optional with an inverse, nothing unique,
/// and nothing removed or renamed once it's deployed to Production. `@Model` needs full defaults (`Date.now`), which
/// SwiftLint calls redundant, hence the `redundant_type_annotation` disables.
enum SchemaV3: VersionedSchema {
    static let versionIdentifier = Schema.Version(3, 0, 0)

    static var models: [any PersistentModel.Type] {
        [BusinessProfile.self, Client.self, Invoice.self, LineItem.self, SavedItem.self, TaxRate.self]
    }
}

enum InvoiceBirdMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self, SchemaV3.self]
    }

    static var stages: [MigrationStage] {
        [
            .lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self),
            .lightweight(fromVersion: SchemaV2.self, toVersion: SchemaV3.self),
        ]
    }
}
