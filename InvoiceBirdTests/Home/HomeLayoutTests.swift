@testable import Invoice_Bird
import SwiftUI
import Testing

/// When Home shows By month's rows in two columns under a taller, full-width chart (board HomeRows, option A, on the
/// iPhone Duo's inner screen) and when it keeps the iPhone's single list.
struct HomeLayoutTests {
    @Test func `the Duo's inner screen shows By month in two columns`() {
        // 951 pt less the system's column of bar buttons and tabs, as measured on the simulator.
        #expect(HomeLayout(width: 867, sizeClass: .regular, typeSize: .large) == .twoColumns)
    }

    @Test func `two columns from 552 pt: two 260 pt columns and the side padding`() {
        // 2 × 260 + 2 × 16.
        #expect(HomeLayout(width: 551, sizeClass: .regular, typeSize: .large) == .oneColumn)
        #expect(HomeLayout(width: 552, sizeClass: .regular, typeSize: .large) == .twoColumns)
    }

    @Test(arguments: [UserInterfaceSizeClass.compact, nil])
    func `the iPhone and the Duo folded keep one list, however wide`(sizeClass: UserInterfaceSizeClass?) {
        #expect(HomeLayout(width: 1000, sizeClass: sizeClass, typeSize: .large) == .oneColumn)
    }

    @Test func `at accessibility text sizes the rows keep the whole width, in one list`() {
        #expect(HomeLayout(width: 867, sizeClass: .regular, typeSize: .accessibility1) == .oneColumn)
        #expect(HomeLayout(width: 867, sizeClass: .regular, typeSize: .xxxLarge) == .twoColumns)
    }

    @Test func `the newest months run down the left column, the older ones down the right`() {
        let months = Array((1 ... 12).reversed())
        let columns = HomeLayout.columns(of: months)
        #expect(columns.left == [12, 11, 10, 9, 8, 7])
        #expect(columns.right == [6, 5, 4, 3, 2, 1])
    }

    @Test func `an odd number of months puts the extra one on the left`() {
        let columns = HomeLayout.columns(of: [7, 6, 5, 4, 3, 2, 1])
        #expect(columns.left == [7, 6, 5, 4])
        #expect(columns.right == [3, 2, 1])
        #expect(HomeLayout.columns(of: [1]).left == [1])
        #expect(HomeLayout.columns(of: [1]).right.isEmpty)
    }

    @Test func `with the rows in two columns the chart is taller, as on the board`() {
        #expect(HomeLayout.twoColumns.chartHeight == 170)
        #expect(HomeLayout.oneColumn.chartHeight == 104)
    }
}
