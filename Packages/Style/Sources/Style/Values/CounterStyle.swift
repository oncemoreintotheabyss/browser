/// Counter styles: CSS Counter Styles 3. The predefined styles of sections
/// 6 and 7 that are simple to state are defined here; the others, and any
/// `@counter-style` rule (which Style drops), fall back to `decimal`, as a
/// counter style that does not exist does.
struct CounterStyle {
  /// How a value becomes symbols (section 3.1).
  enum System {
    /// The symbols in turn, around and around.
    case cyclic([String])
    /// Place-value digits.
    case numeric([String])
    /// Bijective digits: no zero, `a` to `z` then `aa`.
    case alphabetic([String])
    /// Sums of weighted symbols, largest first.
    case additive([AdditiveSymbol])
  }

  struct AdditiveSymbol {
    var weight: Int
    var symbol: String
  }

  var system: System
  var suffix = ". "
  /// The values the style can represent; others use `decimal`.
  var range: ClosedRange<Int> = Int.min...Int.max
  /// The least number of digits, padded with the first symbol.
  var padding = 0

  /// The marker string for `list-style-type` (CSS Lists 3, section 3.4):
  /// the representation, then the suffix. No predefined style has a
  /// prefix.
  static func markerString(_ value: Int, style name: String) -> String {
    let style = named(name)
    guard style.range.contains(value) else { return decimal.representation(value) + ". " }
    return style.representation(value) + style.suffix
  }

  /// "Generate a counter representation" (section 2.2) without prefix
  /// and suffix, as `counter()` and `counters()` use it.
  static func representation(_ value: Int, style name: String) -> String {
    if name == "none" { return "" }
    let style = named(name)
    guard style.range.contains(value) else { return decimal.representation(value) }
    return style.representation(value)
  }

  /// The representation of a value in range: the negative sign `-` for a
  /// system that uses it (section 3.2), padding, then the symbols.
  func representation(_ value: Int) -> String {
    switch system {
    case .cyclic(let symbols):
      let index = (value - 1) % symbols.count
      return symbols[index < 0 ? index + symbols.count : index]
    case .numeric(let digits):
      let magnitude = value.magnitude
      var text = Self.numeric(magnitude, digits)
      let width = text.count
      if width < padding { text = String(repeating: digits[0], count: padding - width) + text }
      return value < 0 ? "-" + text : text
    case .alphabetic(let letters):
      return Self.alphabetic(value, letters)
    case .additive(let symbols):
      return Self.additive(value, symbols)
    }
  }

  private static func numeric(_ value: UInt, _ digits: [String]) -> String {
    let base = UInt(digits.count)
    var remaining = value
    var text = ""
    repeat {
      text = digits[Int(remaining % base)] + text
      remaining /= base
    } while remaining > 0
    return text
  }

  private static func alphabetic(_ value: Int, _ letters: [String]) -> String {
    var remaining = value
    var text = ""
    while remaining > 0 {
      remaining -= 1
      text = letters[remaining % letters.count] + text
      remaining /= letters.count
    }
    return text
  }

  private static func additive(_ value: Int, _ symbols: [AdditiveSymbol]) -> String {
    var remaining = value
    var text = ""
    for symbol in symbols where symbol.weight > 0 {
      while remaining >= symbol.weight {
        text += symbol.symbol
        remaining -= symbol.weight
      }
    }
    return text
  }

  /// The predefined style of that name, or `decimal`.
  static func named(_ name: String) -> Self {
    CounterStyles.table[name] ?? decimal
  }

  static let decimal = Self(system: .numeric(CounterStyles.digits("0123456789")))

  static func isPredefined(_ name: String) -> Bool {
    CounterStyles.predefinedNames.contains(name)
  }
}
