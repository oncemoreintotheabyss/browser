extension String {
  /// The letters and digits alone, in lowercase, to compare texts whose quotation marks,
  /// dashes, and spaces differ.
  var lettersAndDigits: String {
    lowercased().filter { $0.isLetter || $0.isNumber }
  }
}
