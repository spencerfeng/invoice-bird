import SwiftUI

extension Binding where Value == Bool {
    /// Runs a change that saves, setting this flag (the save-failed alert) if it throws.
    func attempt(_ change: () throws -> Void) {
        do {
            try change()
        } catch {
            wrappedValue = true
        }
    }
}
