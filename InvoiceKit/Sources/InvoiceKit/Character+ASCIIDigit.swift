/// For text that must be plain digits: `isNumber` would also accept "１２" (full-width) and "½".
extension Character {
    var isASCIIDigit: Bool {
        ("0" ... "9").contains(self)
    }
}
