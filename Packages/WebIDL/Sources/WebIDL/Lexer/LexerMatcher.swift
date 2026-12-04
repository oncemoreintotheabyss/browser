/// The lengths of the matches of each of the grammar's regular expressions at one position, or 0
/// for no match.
///
/// https://webidl.spec.whatwg.org/#idl-grammar
struct LexerMatcher {
  let scalars: [Unicode.Scalar]
  let start: Int

  /// `/[\t\n\r ]+/`
  func whitespaceLength() -> Int {
    countWhile(from: start) { [" ", "\t", "\n", "\r"].contains($0) }
  }

  /// `/\/\/.*|\/\*(.|\n)*?\*\//`
  func commentLength() -> Int {
    guard scalar(at: start) == "/" else { return 0 }
    if scalar(at: start + 1) == "/" {
      return 2 + countWhile(from: start + 2) { $0 != "\n" }
    }
    guard scalar(at: start + 1) == "*" else { return 0 }
    var index = start + 2
    while index + 1 < scalars.count {
      if scalars[index] == "*" && scalars[index + 1] == "/" {
        return index + 2 - start
      }
      index += 1
    }
    return 0
  }

  /// `/[_-]?[A-Za-z][0-9A-Z_a-z-]*/`
  func identifierLength() -> Int {
    var index = start
    if let first = scalar(at: index), first == "_" || first == "-" {
      index += 1
    }
    guard let letter = scalar(at: index), isLetter(letter) else { return 0 }
    index += 1
    index += countWhile(from: index) { isLetter($0) || isDigit($0) || $0 == "_" || $0 == "-" }
    return index - start
  }

  /// `/-?([1-9][0-9]*|0[Xx][0-9A-Fa-f]+|0[0-7]*)/`
  func integerLength() -> Int {
    var index = start
    if scalar(at: index) == "-" {
      index += 1
    }
    guard let first = scalar(at: index), isDigit(first) else { return 0 }
    index += 1
    if first != "0" {
      return index + countWhile(from: index, isDigit) - start
    }
    if let marker = scalar(at: index), marker == "x" || marker == "X" {
      let hexDigits = countWhile(from: index + 1, isHexDigit)
      if hexDigits > 0 {
        return index + 1 + hexDigits - start
      }
    }
    return index + countWhile(from: index) { ("0"..."7").contains($0) } - start
  }

  /// `/-?(([0-9]+\.[0-9]*|[0-9]*\.[0-9]+)([Ee][+-]?[0-9]+)?|[0-9]+[Ee][+-]?[0-9]+)/`
  func decimalLength() -> Int {
    var index = start
    if scalar(at: index) == "-" {
      index += 1
    }
    let integerDigits = countWhile(from: index, isDigit)
    index += integerDigits
    guard scalar(at: index) == "." else {
      let exponent = exponentLength(at: index)
      return integerDigits > 0 && exponent > 0 ? index + exponent - start : 0
    }
    index += 1
    let fractionDigits = countWhile(from: index, isDigit)
    guard integerDigits + fractionDigits > 0 else { return 0 }
    index += fractionDigits
    return index + exponentLength(at: index) - start
  }

  /// `/"[^"]*"/`
  func stringLength() -> Int {
    guard scalar(at: start) == "\"" else { return 0 }
    let content = countWhile(from: start + 1) { $0 != "\"" }
    return scalar(at: start + 1 + content) == "\"" ? content + 2 : 0
  }

  /// The length of the punctuation terminal symbol here, such as `(` or `...`.
  func punctuationLength() -> Int {
    if scalar(at: start) == ".", scalar(at: start + 1) == ".", scalar(at: start + 2) == "." {
      return 3
    }
    guard let first = scalar(at: start) else { return 0 }
    return TerminalSymbols.punctuation.contains(String(first)) ? 1 : 0
  }

  /// `[Ee][+-]?[0-9]+`
  private func exponentLength(at position: Int) -> Int {
    guard let marker = scalar(at: position), marker == "e" || marker == "E" else { return 0 }
    var index = position + 1
    if let sign = scalar(at: index), sign == "+" || sign == "-" {
      index += 1
    }
    let digits = countWhile(from: index, isDigit)
    return digits > 0 ? index + digits - position : 0
  }

  private func scalar(at index: Int) -> Unicode.Scalar? {
    index < scalars.count ? scalars[index] : nil
  }

  private func countWhile(from index: Int, _ predicate: (Unicode.Scalar) -> Bool) -> Int {
    var end = index
    while end < scalars.count && predicate(scalars[end]) {
      end += 1
    }
    return end - index
  }

  private func isDigit(_ scalar: Unicode.Scalar) -> Bool { ("0"..."9").contains(scalar) }

  private func isHexDigit(_ scalar: Unicode.Scalar) -> Bool {
    isDigit(scalar) || ("a"..."f").contains(scalar) || ("A"..."F").contains(scalar)
  }

  private func isLetter(_ scalar: Unicode.Scalar) -> Bool {
    ("a"..."z").contains(scalar) || ("A"..."Z").contains(scalar)
  }
}
