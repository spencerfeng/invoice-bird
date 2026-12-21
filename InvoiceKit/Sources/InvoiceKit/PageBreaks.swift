/// Where a long invoice's lines break across pages (DESIGN.md, PDF). The app measures line heights; this assigns pages.
public enum PageBreaks {
    /// Line indexes per page. `firstPage` and `laterPages` are the heights left for lines; `totals` must follow the
    /// last line on the last page. If it doesn't fit, the last line moves over with it so totals never sit alone; if
    /// even that won't fit, the last page holds only totals. A line taller than a page gets its own.
    public static func split(lineHeights: [Double], firstPage: Double, laterPages: Double, totals: Double) -> [[Int]] {
        var pages: [[Int]] = [[]]
        var room = firstPage
        for (index, height) in lineHeights.enumerated() {
            if height > room, !(pages[pages.count - 1].isEmpty) {
                pages.append([])
                room = laterPages
            }
            pages[pages.count - 1].append(index)
            room -= height
        }
        guard totals > room, let last = pages[pages.count - 1].last else { return pages }
        let lastFitsWithTotals = lineHeights[last] + totals <= laterPages
        let leavesLinesBehind = pages[pages.count - 1].count > 1 || pages.count > 1
        if lastFitsWithTotals, leavesLinesBehind {
            pages[pages.count - 1].removeLast()
            if pages[pages.count - 1].isEmpty {
                pages.removeLast()
            }
            pages.append([last])
        } else {
            pages.append([])
        }
        return pages
    }
}
