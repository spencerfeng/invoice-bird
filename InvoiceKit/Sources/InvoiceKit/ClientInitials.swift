/// The two letters in a client row's tile (board Clients): "Harbor & Pine" → "HP".
public enum ClientInitials {
    /// The first character of the first two words that start with a letter or digit, upper-cased.
    public static func of(_ name: String) -> String {
        name.split(whereSeparator: \.isWhitespace)
            .compactMap { word in word.first { $0.isLetter || $0.isNumber } }
            .prefix(2)
            .map { $0.uppercased() }
            .joined()
    }
}
