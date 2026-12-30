import StyleOutput

/// SVG path data, read from
/// [SVG 2's grammar](https://svgwg.org/svg2-draft/paths.html#PathDataBNF):
/// the string inside `path()`, as the `shape()` commands it equals. CSS
/// Shapes 1 makes a `path()` whose string does not match, or matches but
/// draws nothing, invalid.
struct SVGPathDataGrammar {
  private var scanner: SVGPathDataScanner
  private var commands: [ShapeCommand] = []

  /// The commands of `data`, or nil when it is not path data with at least
  /// one command.
  static func commands(_ data: String) -> [ShapeCommand]? {
    var grammar = SVGPathDataGrammar(scanner: SVGPathDataScanner(data))
    return grammar.path() ? grammar.commands : nil
  }

  private init(scanner: SVGPathDataScanner) {
    self.scanner = scanner
  }

  /// `wsp* moveto ( wsp* drawto_command )* wsp*`, with a moveto required,
  /// since an empty path is invalid in CSS.
  private mutating func path() -> Bool {
    scanner.skipWhitespace()
    guard let first = scanner.next, "Mm".unicodeScalars.contains(first) else { return false }
    while let letter = scanner.consume() {
      guard command(Character(letter)) else { return false }
      scanner.skipWhitespace()
    }
    return true
  }

  /// The arguments after a command letter, repeated as often as they come:
  /// each group is a command of its own, those after a moveto's first
  /// linetos.
  private mutating func command(_ letter: Character) -> Bool {
    let isRelative = letter.isLowercase
    switch letter.lowercased() {
    case "z":
      commands.append(.close)
      return true
    case "a":
      return repeated {
        $0.arc()
      } add: {
        Self.arc($0, isRelative: isRelative)
      }
    case "c": return coordinates(6) { Self.cubic($0, isRelative: isRelative) }
    case "h":
      return coordinates(1) {
        .horizontalLine(offset: .length(pixels: $0[0]), isRelative: isRelative)
      }
    case "l": return coordinates(2) { .line(end: Self.end($0, isRelative: isRelative)) }
    case "m":
      let start = commands.count
      guard coordinates(2, { .line(end: Self.end($0, isRelative: isRelative)) }) else {
        return false
      }
      if case .line(let end) = commands[start] { commands[start] = .move(end: end) }
      return true
    case "q": return coordinates(4) { Self.quadratic($0, isRelative: isRelative) }
    case "s": return coordinates(4) { Self.smooth($0, isRelative: isRelative) }
    case "t":
      return coordinates(2) { .smooth(end: Self.end($0, isRelative: isRelative), control: nil) }
    case "v":
      return coordinates(1) {
        .verticalLine(offset: .length(pixels: $0[0]), isRelative: isRelative)
      }
    default: return false
    }
  }

  /// One or more groups of `count` coordinates, a command each.
  private mutating func coordinates(_ count: Int, _ command: ([Double]) -> ShapeCommand) -> Bool {
    repeated {
      $0.coordinates(count)
    } add: {
      command($0)
    }
  }

  /// `wsp*` then one or more groups of arguments, separated by an optional
  /// `comma_wsp`.
  private mutating func repeated<Arguments>(
    _ read: (inout SVGPathDataScanner) -> Arguments?, add command: (Arguments) -> ShapeCommand
  ) -> Bool {
    scanner.skipWhitespace()
    guard let first = read(&scanner) else { return false }
    commands.append(command(first))
    while true {
      var next = scanner
      _ = next.commaWhitespace()
      guard let arguments = read(&next) else { return true }
      commands.append(command(arguments))
      scanner = next
    }
  }

  // MARK: - Commands

  private static func point(_ numbers: ArraySlice<Double>) -> BackgroundPosition {
    BackgroundPosition(
      horizontal: .length(pixels: numbers.first ?? 0), vertical: .length(pixels: numbers.last ?? 0))
  }

  /// The last two of a command's coordinates.
  private static func end(_ numbers: [Double], isRelative: Bool) -> ShapeEndPoint {
    ShapeEndPoint(point(numbers.suffix(2)), isRelative: isRelative)
  }

  /// A control point: from the command's start when it is relative.
  private static func control(_ numbers: ArraySlice<Double>, isRelative: Bool)
    -> ShapeControlPoint
  {
    ShapeControlPoint(point(numbers), from: isRelative ? .start : .origin)
  }

  private static func cubic(_ numbers: [Double], isRelative: Bool) -> ShapeCommand {
    .curve(
      end: end(numbers, isRelative: isRelative),
      first: control(numbers[0..<2], isRelative: isRelative),
      second: control(numbers[2..<4], isRelative: isRelative))
  }

  private static func quadratic(_ numbers: [Double], isRelative: Bool) -> ShapeCommand {
    .curve(
      end: end(numbers, isRelative: isRelative),
      first: control(numbers[0..<2], isRelative: isRelative), second: nil)
  }

  private static func smooth(_ numbers: [Double], isRelative: Bool) -> ShapeCommand {
    .smooth(
      end: end(numbers, isRelative: isRelative),
      control: control(numbers[0..<2], isRelative: isRelative))
  }

  private static func arc(_ arguments: SVGPathDataScanner.Arc, isRelative: Bool) -> ShapeCommand {
    .arc(
      end: end(arguments.end, isRelative: isRelative),
      ellipse: ShapeArcEllipse(
        horizontalRadius: .length(pixels: arguments.radii[0]),
        verticalRadius: .length(pixels: arguments.radii[1]), isClockwise: arguments.isClockwise,
        isLarge: arguments.isLarge, rotation: arguments.rotation))
  }
}
