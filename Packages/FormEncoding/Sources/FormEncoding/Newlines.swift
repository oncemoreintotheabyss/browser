/// HTML's newline normalization for form entries: every CR not followed by
/// LF, and every LF not preceded by CR, becomes CR LF.
///
/// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#converting-an-entry-list-to-a-list-of-name-value-pairs
enum Newlines {
  static func normalized(_ text: String) -> String {
    var result = ""
    var scalars = text.unicodeScalars.makeIterator()
    var pending = scalars.next()
    while let scalar = pending {
      pending = scalars.next()
      switch scalar {
      case "\r":
        result += "\r\n"
        if pending == "\n" { pending = scalars.next() }
      case "\n":
        result += "\r\n"
      default:
        result.unicodeScalars.append(scalar)
      }
    }
    return result
  }
}
