/// Where a long invoice's lines break across pages (DESIGN.md, PDF: multi-page when lines overflow). The app
/// measures each line's height on the page; this decides which lines go on which page.
public enum PageBreaks {
    /// The line indexes on each page, in order. `firstPage` and `laterPages` are the heights left for lines
    /// (the first page also carries the header); `totals` is the block that must follow the last line (the
    /// totals, notes and payment details), always on the last page. Pages fill in order. If the totals don't
    /// fit after the last line, that line moves over with them, so the totals never sit alone; when even that
    /// won't fit (a lone line under the header, or a very tall totals block), the last page holds only the
    /// totals and has no lines. A line taller than a page still gets a page of its own.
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
