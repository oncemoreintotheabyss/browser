/// SVG path data, matched against
/// [SVG 2's grammar](https://svgwg.org/svg2-draft/paths.html#PathDataBNF):
/// the string inside `path()`. CSS Shapes 1 makes a `path()` whose string
/// does not match, or matches but draws nothing, invalid.
/// Nothing draws a path yet, so this only says whether the string matches.
struct SVGPathDataGrammar {
  private let scalars: [Unicode.Scalar]
  private var position = 0

  /// Whether `data` is path data with at least one command.
  static func matches(_ data: String) -> Bool {
    var grammar = SVGPathDataGrammar(scalars: Array(data.unicodeScalars))
    return grammar.path()
  }

  private init(scalars: [Unicode.Scalar]) {
    self.scalars = scalars
  }

  private var next: Unicode.Scalar? {
    position < scalars.count ? scalars[position] : nil
  }

  /// `wsp* moveto ( wsp* drawto_command )* wsp*`, with a moveto required,
  /// since an empty path is invalid in CSS.
  private mutating func path() -> Bool {
    skipWhitespace()
    guard let first = next, "Mm".unicodeScalars.contains(first) else { return false }
    while let command = next {
      position += 1
      guard arguments(of: command) else { return false }
      skipWhitespace()
    }
    return true
  }

  /// The arguments after a command letter, repeated as often as they come.
  private mutating func arguments(of command: Unicode.Scalar) -> Bool {
    switch Character(command).lowercased() {
    case "z": return true
    case "m", "l", "t": return sequence(of: 2)
    case "h", "v": return sequence(of: 1)
    case "c": return sequence(of: 6)
    case "s", "q": return sequence(of: 4)
    case "a": return arcSequence()
    default: return false
    }
  }

  /// `wsp*` then one or more groups of `count` coordinates, each separated
  /// by an optional `comma_wsp`.
  private mutating func sequence(of count: Int) -> Bool {
    skipWhitespace()
    guard coordinates(count) else { return false }
    while true {
      let start = position
      _ = commaWhitespace()
      guard coordinates(count) else {
        position = start
        return true
      }
    }
  }

  /// `count` coordinates, with an optional `comma_wsp` between each two.
  private mutating func coordinates(_ count: Int) -> Bool {
    for index in 0..<count {
      if index > 0 { _ = commaWhitespace() }
      guard number() else { return false }
    }
    return true
  }

  /// `wsp*` then one or more `elliptical_arc_argument`s, separated by an
  /// optional `comma_wsp`.
  private mutating func arcSequence() -> Bool {
    skipWhitespace()
    guard arcArgument() else { return false }
    while true {
      let start = position
      _ = commaWhitespace()
      guard arcArgument() else {
        position = start
        return true
      }
    }
  }

  /// `number comma_wsp? number comma_wsp? number comma_wsp flag comma_wsp?
  /// flag comma_wsp? coordinate_pair`: two radii must not be negative.
  private mutating func arcArgument() -> Bool {
    guard number(allowsSign: false) else { return false }
    _ = commaWhitespace()
    guard number(allowsSign: false) else { return false }
    _ = commaWhitespace()
    guard number(), commaWhitespace(), flag() else { return false }
    _ = commaWhitespace()
    guard flag() else { return false }
    _ = commaWhitespace()
    return coordinates(2)
  }

  /// `"0" | "1"`.
  private mutating func flag() -> Bool {
    guard let scalar = next, scalar == "0" || scalar == "1" else { return false }
    position += 1
    return true
  }

  /// `sign? ( digit* "." digit+ | digit+ ) exponent?`.
  private mutating func number(allowsSign: Bool = true) -> Bool {
    if allowsSign, let scalar = next, scalar == "+" || scalar == "-" { position += 1 }
    let integerDigits = digits()
    if next == ".", position + 1 < scalars.count, isDigit(scalars[position + 1]) {
      position += 1
      _ = digits()
    } else if integerDigits == 0 {
      return false
    }
    exponent()
    return true
  }

  /// `( "e" | "E" ) sign? digit+`, when it is all there.
  private mutating func exponent() {
    guard let scalar = next, scalar == "e" || scalar == "E" else { return }
    let start = position
    position += 1
    if let sign = next, sign == "+" || sign == "-" { position += 1 }
    if digits() == 0 { position = start }
  }

  /// `digit*`, returning how many it consumed.
  private mutating func digits() -> Int {
    let start = position
    while let scalar = next, isDigit(scalar) { position += 1 }
    return position - start
  }

  private func isDigit(_ scalar: Unicode.Scalar) -> Bool {
    ("0"..."9").contains(scalar)
  }

  /// `( wsp+ ","? wsp* ) | ( "," wsp* )`, returning whether it consumed any.
  private mutating func commaWhitespace() -> Bool {
    let start = position
    skipWhitespace()
    if next == "," { position += 1 }
    skipWhitespace()
    return position > start
  }

  /// `wsp*`.
  private mutating func skipWhitespace() {
    while let scalar = next, Self.whitespace.contains(scalar) { position += 1 }
  }

  /// `#x9 | #x20 | #xA | #xC | #xD`.
  private static let whitespace: Set<Unicode.Scalar> = ["\t", " ", "\n", "\u{C}", "\r"]
}
