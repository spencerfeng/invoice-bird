import Foundation
import SwiftData

/// The first store version. After the first App Store release, every change adds a version and a stage in
/// ``InvoiceBirdMigrationPlan``; until then it may change in place (BUILD_PLAN, decided 2026-12-14), and development
/// installs must be deleted.
///
/// CloudKit rules from day one: every property optional or defaulted, every relationship optional with an inverse,
/// nothing unique. `@Model` needs full defaults (`Date.now`), which SwiftLint calls redundant, hence the
/// `redundant_type_annotation` disables.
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
