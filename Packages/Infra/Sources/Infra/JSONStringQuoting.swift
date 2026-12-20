/// QuoteJSONString: `string` in double quotes, with the quote, the backslash, and the C0
/// controls escaped, the five with short forms as `\b`, `\t`, `\n`, `\f`, and `\r`, the rest
/// as `\u` and four lowercase hex digits. Everything else is written as it is.
///
/// https://tc39.es/ecma262/#sec-quotejsonstring
func quotedJSONString(_ string: String) -> String {
  var result = "\""
  for scalar in string.unicodeScalars {
    switch scalar {
    case "\u{08}": result += "\\b"
    case "\t": result += "\\t"
    case "\n": result += "\\n"
    case "\u{0C}": result += "\\f"
    case "\r": result += "\\r"
    case "\"": result += "\\\""
    case "\\": result += "\\\\"
    case "\u{00}"..."\u{1F}": result += "\\u" + fourHexadecimalDigits(scalar.value)
    default: result.unicodeScalars.append(scalar)
    }
  }
  return result + "\""
}

private func fourHexadecimalDigits(_ value: UInt32) -> String {
  let digits = String(value, radix: 16)
  return String(repeating: "0", count: 4 - digits.count) + digits
}
