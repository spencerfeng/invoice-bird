import Foundation

/// The setup and client forms' email check (DESIGN.md: optional, but must look like an email if filled). Only a
/// sanity check of the shape, name@domain.tld; whether the address exists is up to the person.
public enum EmailAddress {
    public static func looksValid(_ text: String) -> Bool {
        let address = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = address.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, !address.contains(where: \.isWhitespace) else { return false }
        let labels = parts[1].split(separator: ".", omittingEmptySubsequences: false)
        return labels.count >= 2 && labels.allSatisfy { !$0.isEmpty }
    }
}
