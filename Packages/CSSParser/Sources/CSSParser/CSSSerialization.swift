/// The serialization rules of the CSS Object Model that every CSS grammar
/// shares: "Common Serializing Idioms",
/// <https://drafts.csswg.org/cssom/#common-serializing-idioms>.
///
/// They undo the tokenizer: the serialization of a name tokenizes back to
/// an identifier with that name. The exceptions are U+0000, which is
/// written as U+FFFD, and the few code points from U+0080 up that CSS
/// Syntax does not allow in a name, which the CSSOM writes as they are.
public enum CSSSerialization {
  /// "Serialize an identifier": `name` written so that it tokenizes as an
  /// identifier, with every code point that could not appear there escaped.
  public static func identifier(_ name: String) -> String {
    var result = ""
    let scalars = Array(name.unicodeScalars)
    for (index, scalar) in scalars.enumerated() {
      switch scalar.value {
      case 0x00:
        result.unicodeScalars.append("\u{FFFD}")
      case 0x01...0x1F, 0x7F:
        result += escapedAsCodePoint(scalar)
      case 0x30...0x39 where index == 0 || (index == 1 && scalars[0] == "-"):
        result += escapedAsCodePoint(scalar)
      case 0x2D where index == 0 && scalars.count == 1:
        result += "\\-"
      default:
        if scalar.value < 0x80 && !scalar.isIdent {
          result += "\\"
        }
        result.unicodeScalars.append(scalar)
      }
    }
    return result
  }

  /// "Serialize a string": `value` between double quotes, with quotes,
  /// backslashes, and control characters escaped.
  public static func string(_ value: String) -> String {
    var result = "\""
    for scalar in value.unicodeScalars {
      switch scalar.value {
      case 0x00:
        result.unicodeScalars.append("\u{FFFD}")
      case 0x01...0x1F, 0x7F:
        result += escapedAsCodePoint(scalar)
      case 0x22, 0x5C:
        result += "\\"
        result.unicodeScalars.append(scalar)
      default:
        result.unicodeScalars.append(scalar)
      }
    }
    return result + "\""
  }

  /// "Serialize an `<an+b>` value" (CSS Syntax Level 3, section 9.1): the
  /// offset alone when the step is zero, and otherwise the step, `n`, and
  /// the offset when it is not zero.
  public static func anPlusB(_ value: CSSAnPlusB) -> String {
    guard value.step != 0 else { return String(value.offset) }
    var result: String
    switch value.step {
    case 1: result = "n"
    case -1: result = "-n"
    default: result = "\(value.step)n"
    }
    if value.offset > 0 {
      result += "+\(value.offset)"
    } else if value.offset < 0 {
      result += String(value.offset)
    }
    return result
  }

  /// "Escape a character as code point": a backslash, the code point in
  /// lowercase hexadecimal, and a space.
  private static func escapedAsCodePoint(_ scalar: Unicode.Scalar) -> String {
    "\\" + String(scalar.value, radix: 16) + " "
  }
}
