/// A value of a JavaScript array literal that holds only strings and arrays:
/// the shape some web-platform-tests keep their cases in, as `var tests =
/// [...]` at the top of a script. Reading the literal is all that is needed
/// to run those tests without a JavaScript engine.
enum ScriptValue: Equatable {
  case array([ScriptValue])
  case string(String)

  /// The elements, when this is an array.
  var elements: [ScriptValue] {
    if case .array(let elements) = self { elements } else { [] }
  }

  /// The text, when this is a string.
  var text: String? {
    if case .string(let text) = self { text } else { nil }
  }

  /// Reads the array literal assigned to the variable `name` in `script`:
  /// `var name = [...]`.
  ///
  /// - Returns: `nil` when there is no such assignment or the literal holds
  ///   something other than strings and arrays.
  static func array(assignedTo name: String, in script: String) -> ScriptValue? {
    guard let assignment = script.range(of: "var \(name) = [") else { return nil }
    let start = script.index(before: assignment.upperBound)
    var scanner = ScriptLiteralScanner(scalars: Array(script[start...].unicodeScalars))
    return scanner.scanValue()
  }
}

/// A scanner for the subset of JavaScript literals ``ScriptValue`` holds,
/// with line and block comments between them.
private struct ScriptLiteralScanner {
  let scalars: [Unicode.Scalar]
  var position = 0

  var next: Unicode.Scalar? {
    position < scalars.count ? scalars[position] : nil
  }

  mutating func scanValue() -> ScriptValue? {
    skipSpaceAndComments()
    switch next {
    case "[": return scanArray()
    case "'", "\"": return scanString().map { .string($0) }
    default: return nil
    }
  }

  private mutating func scanArray() -> ScriptValue? {
    position += 1
    var elements: [ScriptValue] = []
    while true {
      skipSpaceAndComments()
      if next == "]" {
        position += 1
        return .array(elements)
      }
      guard let element = scanValue() else { return nil }
      elements.append(element)
      skipSpaceAndComments()
      if next == "," {
        position += 1
      }
    }
  }

  private mutating func scanString() -> String? {
    guard let quote = next else { return nil }
    position += 1
    var text = String.UnicodeScalarView()
    while let scalar = next {
      position += 1
      if scalar == quote {
        return String(text)
      }
      guard scalar == "\\" else {
        text.append(scalar)
        continue
      }
      guard let escaped = scanEscape() else { return nil }
      text.append(escaped)
    }
    return nil
  }

  /// What the escape after a backslash stands for.
  private mutating func scanEscape() -> Unicode.Scalar? {
    guard let scalar = next else { return nil }
    position += 1
    switch scalar {
    case "n": return "\n"
    case "r": return "\r"
    case "t": return "\t"
    case "u":
      guard position + 4 <= scalars.count else { return nil }
      let digits = String(String.UnicodeScalarView(scalars[position..<position + 4]))
      position += 4
      return UInt32(digits, radix: 16).flatMap(Unicode.Scalar.init)
    default: return scalar
    }
  }

  private mutating func skipSpaceAndComments() {
    while let scalar = next {
      if scalar.properties.isWhitespace {
        position += 1
      } else if scalar == "/", position + 1 < scalars.count, scalars[position + 1] == "/" {
        while let inComment = next, inComment != "\n" {
          position += 1
        }
      } else if scalar == "/", position + 1 < scalars.count, scalars[position + 1] == "*" {
        position += 2
        while position < scalars.count, !(scalars[position - 1] == "*" && next == "/") {
          position += 1
        }
        position += 1
      } else {
        return
      }
    }
  }
}
