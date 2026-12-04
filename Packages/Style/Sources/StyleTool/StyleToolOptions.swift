import Foundation

/// The arguments of `print-styles`.
public struct StyleToolOptions: Sendable, Equatable {
  public enum Format: Sendable, Equatable {
    /// Each element and its properties that are not at their initial
    /// values, indented like the document.
    case readable
    /// `StyleOutput`'s JSON form of the styled tree.
    case json
  }

  public var input: URL
  public var format: Format = .readable
  public var width = 800.0
  public var height = 600.0
  /// User stylesheets, applied after the user-agent stylesheet.
  public var userStylesheets: [URL] = []

  public static let usage = """
    usage: print-styles [--json] [--width 800] [--height 600] [--user-stylesheet FILE]... FILE

    Parses an HTML file, styles it with the user-agent stylesheet, any user
    stylesheets, and the page's own <style> elements in a viewport of the
    given size, and prints every element with its computed style: the
    properties that are not at their initial values, readable, or the
    StyleOutput JSON of the whole styled tree with --json.
    """

  public struct Failure: Error, CustomStringConvertible {
    public var description: String
  }

  public init(input: URL) {
    self.input = input
  }

  public init(arguments: [String], relativeTo directory: URL) throws {
    var input: URL?
    var options = Self(input: directory)
    var remaining = arguments[...]
    while let argument = remaining.popFirst() {
      switch argument {
      case "--json":
        options.format = .json
      case "--width", "--height":
        guard let text = remaining.popFirst(), let value = Double(text), value > 0 else {
          throw Failure(description: "\(argument) needs a positive number")
        }
        if argument == "--width" { options.width = value } else { options.height = value }
      case "--user-stylesheet":
        guard let path = remaining.popFirst() else {
          throw Failure(description: "--user-stylesheet needs a file")
        }
        options.userStylesheets.append(URL(filePath: path, relativeTo: directory))
      default:
        guard !argument.hasPrefix("--"), input == nil else {
          throw Failure(description: "unexpected argument \(argument)")
        }
        input = URL(filePath: argument, relativeTo: directory)
      }
    }
    guard let input else { throw Failure(description: "no HTML file given") }
    options.input = input
    self = options
  }
}
