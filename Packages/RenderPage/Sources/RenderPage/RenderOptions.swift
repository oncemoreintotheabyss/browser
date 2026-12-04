import Foundation

/// What the tool was asked to do, read from its command-line arguments.
public struct RenderOptions: Sendable, Hashable {
  /// Which stage's output the page starts from.
  public enum Input: Sendable, Hashable {
    /// An HTML file: parsed, styled with the user agent style sheet and
    /// the page's own, laid out, painted, and rasterized.
    case html(URL)

    /// A styled tree as JSON (StyleOutput's form): laid out, painted, and
    /// rasterized.
    case styledTree(URL)

    /// A fragment tree as JSON (Layout's form) and the styled tree it was
    /// laid out from: painted and rasterized.
    case fragmentTree(URL, styledTree: URL)

    /// A display list as JSON (DisplayList's form): rasterized.
    case displayList(URL)
  }

  /// Where the page comes from.
  public var input: Input

  /// Where the PNG goes.
  public var output: URL

  /// The viewport, and the size of the picture, in CSS pixels.
  public var width: Double = 800
  public var height: Double = 600

  /// Device pixels per CSS pixel.
  public var scale: Double = 1

  /// How to call the tool.
  public static let usage = """
    usage: render-page --html FILE --output FILE [--width 800] [--height 600] [--scale 1]
           render-page --styled-tree FILE [--fragment-tree FILE] --output FILE
                       [--width 800] [--height 600] [--scale 1]
           render-page --display-list FILE --output FILE [--width 800] [--height 600] [--scale 1]

    Reads a page, or the output of one stage of the rendering pipeline, and
    runs the stages after it, writing a PNG of the viewport:
      --html            an HTML file: parse, style, layout, paint, raster
      --styled-tree     a styled tree (JSON): layout, paint, raster
      --fragment-tree   with --styled-tree, its fragment tree (JSON): paint, raster
      --display-list    a display list (JSON): raster
    """

  public init(
    input: Input, output: URL, width: Double = 800, height: Double = 600, scale: Double = 1
  ) {
    self.input = input
    self.output = output
    self.width = width
    self.height = height
    self.scale = scale
  }

  /// Reads the arguments, without the program's name.
  public init(arguments: [String]) throws {
    var values: [String: String] = [:]
    var remaining = arguments[...]
    while let name = remaining.popFirst() {
      guard Self.names.contains(name) else { throw RenderError.unknownArgument(name) }
      guard let value = remaining.popFirst() else { throw RenderError.missingValue(name) }
      values[name] = value
    }
    guard let output = values["--output"] else { throw RenderError.missingArgument("--output") }
    self.init(input: try Self.input(from: values), output: URL(filePath: output))
    width = try Self.number(values, "--width") ?? width
    height = try Self.number(values, "--height") ?? height
    scale = try Self.number(values, "--scale") ?? scale
  }

  private static let names: Set<String> = [
    "--display-list", "--fragment-tree", "--height", "--html", "--output", "--scale",
    "--styled-tree", "--width",
  ]

  private static func input(from values: [String: String]) throws -> Input {
    if let html = values["--html"] {
      let others = ["--display-list", "--fragment-tree", "--styled-tree"]
      guard others.allSatisfy({ values[$0] == nil }) else { throw RenderError.ambiguousInput }
      return .html(URL(filePath: html))
    }
    switch (values["--styled-tree"], values["--fragment-tree"], values["--display-list"]) {
    case (let styled?, nil, nil): return .styledTree(URL(filePath: styled))
    case (let styled?, let fragments?, nil):
      return .fragmentTree(URL(filePath: fragments), styledTree: URL(filePath: styled))
    case (nil, nil, let list?): return .displayList(URL(filePath: list))
    default: throw RenderError.ambiguousInput
    }
  }

  private static func number(_ values: [String: String], _ name: String) throws -> Double? {
    guard let text = values[name] else { return nil }
    guard let number = Double(text), number > 0 else {
      throw RenderError.notAPositiveNumber(name, text)
    }
    return number
  }
}

/// Why the tool could not do what it was asked.
public enum RenderError: Error, Hashable, CustomStringConvertible {
  case ambiguousInput
  case missingArgument(String)
  case missingValue(String)
  case notAPositiveNumber(String, String)
  case unknownArgument(String)
  case unreadableFile(String)

  public var description: String {
    switch self {
    case .ambiguousInput:
      "give --html, --styled-tree (and maybe --fragment-tree), or --display-list\n\n\(RenderOptions.usage)"
    case .missingArgument(let name): "\(name) is required\n\n\(RenderOptions.usage)"
    case .missingValue(let name): "\(name) needs a value"
    case .notAPositiveNumber(let name, let text): "\(name) must be a positive number, not \(text)"
    case .unknownArgument(let name): "unknown argument \(name)\n\n\(RenderOptions.usage)"
    case .unreadableFile(let path): "cannot read \(path)"
    }
  }
}
