import SwiftUI

extension View {
    /// The thin red outline a rate or name field gets while it shows an error (DESIGN.md), alongside
    /// ``SwiftUI/View/fieldError(_:)``. Never shown for an empty field.
    func fieldOutline(isInvalid: Bool) -> some View {
        overlay {
            if isInvalid {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(.red, lineWidth: 1)
            }
        }
    }
}
