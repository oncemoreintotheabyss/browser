/// The numbers, flags, and separators of SVG path data, for
/// ``SVGPathDataGrammar``.
struct SVGPathDataScanner {
  private let scalars: [Unicode.Scalar]
  private var position = 0

  init(_ data: String) {
    scalars = Array(data.unicodeScalars)
  }

  /// An `elliptical_arc_argument`.
  struct Arc {
    var radii: [Double]
    var rotation: Double
    var isLarge: Bool
    var isClockwise: Bool
    var end: [Double]
  }

  var next: Unicode.Scalar? {
    position < scalars.count ? scalars[position] : nil
  }

  mutating func consume() -> Unicode.Scalar? {
    guard let scalar = next else { return nil }
    position += 1
    return scalar
  }

  /// `count` coordinates, with an optional `comma_wsp` between each two.
  mutating func coordinates(_ count: Int) -> [Double]? {
    var numbers: [Double] = []
    while numbers.count < count {
      if !numbers.isEmpty { _ = commaWhitespace() }
      guard let number = number() else { return nil }
      numbers.append(number)
    }
    return numbers
  }

  /// `number comma_wsp? number comma_wsp? number comma_wsp flag comma_wsp?
  /// flag comma_wsp? coordinate_pair`: two radii must not be negative.
  mutating func arc() -> Arc? {
    guard let horizontal = number(allowsSign: false) else { return nil }
    _ = commaWhitespace()
    guard let vertical = number(allowsSign: false) else { return nil }
    _ = commaWhitespace()
    guard let rotation = number(), commaWhitespace(), let isLarge = flag() else { return nil }
    _ = commaWhitespace()
    guard let isClockwise = flag() else { return nil }
    _ = commaWhitespace()
    guard let end = coordinates(2) else { return nil }
    return Arc(
      radii: [horizontal, vertical], rotation: rotation, isLarge: isLarge,
      isClockwise: isClockwise, end: end)
  }

  /// `"0" | "1"`.
  private mutating func flag() -> Bool? {
    guard let scalar = next, scalar == "0" || scalar == "1" else { return nil }
    position += 1
    return scalar == "1"
  }

  /// `sign? ( digit* "." digit+ | digit+ ) exponent?`.
  private mutating func number(allowsSign: Bool = true) -> Double? {
    let start = position
    if allowsSign, let scalar = next, scalar == "+" || scalar == "-" { position += 1 }
    let integerDigits = digits()
    if next == ".", position + 1 < scalars.count, isDigit(scalars[position + 1]) {
      position += 1
      _ = digits()
    } else if integerDigits == 0 {
      return nil
    }
    exponent()
    var text = String.UnicodeScalarView()
    text.append(contentsOf: scalars[start..<position])
    return Double(String(text)).flatMap { $0.isFinite ? $0 : nil }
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
  mutating func commaWhitespace() -> Bool {
    let start = position
    skipWhitespace()
    if next == "," { position += 1 }
    skipWhitespace()
    return position > start
  }

  /// `wsp*`.
  mutating func skipWhitespace() {
    while let scalar = next, Self.whitespace.contains(scalar) { position += 1 }
  }

  /// `#x9 | #x20 | #xA | #xC | #xD`.
  private static let whitespace: Set<Unicode.Scalar> = ["\t", " ", "\n", "\u{C}", "\r"]
}
