@testable import Invoice_Bird
import SwiftUI
import Testing

/// When Invoice Template puts the templates and colours in a column beside a large preview (board Templates, on the
/// iPhone Duo's inner screen) and when it keeps the iPhone's single column.
struct TemplatePickerLayoutTests {
    @Test func `the Duo's inner screen puts the preview beside the templates`() {
        // 951 pt less the system's column of bar buttons and tabs, as measured on the simulator.
        #expect(TemplatePickerLayout(width: 867, sizeClass: .regular, typeSize: .large) == .sideBySide)
    }

    @Test func `side by side from 736 pt: the 360 pt column, the gap, a 280 pt preview in its card and the sides`() {
        // 360 + 28 + (280 + 2 × 18) + 2 × 16.
        #expect(TemplatePickerLayout(width: 735, sizeClass: .regular, typeSize: .large) == .stacked)
        #expect(TemplatePickerLayout(width: 736, sizeClass: .regular, typeSize: .large) == .sideBySide)
    }

    @Test(arguments: [UserInterfaceSizeClass.compact, nil])
    func `the iPhone and the Duo folded keep one column, however wide`(sizeClass: UserInterfaceSizeClass?) {
        #expect(TemplatePickerLayout(width: 1000, sizeClass: sizeClass, typeSize: .large) == .stacked)
    }

    @Test func `at accessibility text sizes everything keeps the whole width, in one column`() {
        #expect(TemplatePickerLayout(width: 867, sizeClass: .regular, typeSize: .accessibility1) == .stacked)
        #expect(TemplatePickerLayout(width: 867, sizeClass: .regular, typeSize: .xxxLarge) == .sideBySide)
    }

    @Test func `the preview is the iPhone's 240 pt in one column`() {
        #expect(TemplatePickerLayout.stacked.previewWidth(in: 402) == 240)
    }

    @Test func `beside the templates the preview takes the room it has, up to 320 pt as on the board`() {
        #expect(TemplatePickerLayout.sideBySide.previewWidth(in: 867) == 320)
        #expect(TemplatePickerLayout.sideBySide.previewWidth(in: 736) == 280)
        #expect(TemplatePickerLayout.sideBySide.previewWidth(in: 760) == 304)
    }
}
