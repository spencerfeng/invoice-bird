import SwiftUI

extension Color {
    /// "#RRGGBB" in sRGB, for a colour from the system colour picker.
    var hex: String {
        let resolved = resolve(in: EnvironmentValues())
        func byte(_ value: Float) -> Int {
            Int((min(1, max(0, value)) * 255).rounded())
        }
        return String(format: "#%02X%02X%02X", byte(resolved.red), byte(resolved.green), byte(resolved.blue))
    }
}
