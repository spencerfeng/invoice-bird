extension String {
    /// Adds a zero-width space after the @ and each dot, so a long email wraps there instead of being hyphenated
    /// mid-word at large text sizes. For display only: VoiceOver and copying should use the original.
    var withEmailLineBreaks: String {
        var result = ""
        for character in self {
            result.append(character)
            if character == "@" || character == "." {
                result.append("\u{200B}")
            }
        }
        return result
    }
}
