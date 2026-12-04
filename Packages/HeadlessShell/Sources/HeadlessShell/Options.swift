/// What the command line asked for.
struct Options: Equatable {
  enum Format: Equatable {
    /// The html5lib tree-construction tests' format.
    case html5lib

    /// An indented outline with tags written as in markup.
    case outline
  }

  struct UsageError: Error, Equatable {
    var message: String
  }

  static let usage = """
    usage: HeadlessShell [options] [file or URL]

    Loads an HTML file, an http, https, or file URL, or standard input (when there is no
    argument or it is -), parses it into the DOM, and prints the tree. The outline starts
    with the encoding the bytes were decoded with and its confidence.

    options:
      --format outline|html5lib   how to print the tree (default: outline)
      --fragment <context>        parse as a fragment inside this element, as innerHTML
                                  does: td, or svg path, or math mi
      --scripting on|off          the scripting flag; it changes how <noscript> is
                                  parsed (default: off; scripts never run)
      --help                      print this help
    """

  var format = Format.outline
  var fragmentContext: String?
  var isScriptingEnabled = false
  var inputPath: String?
  var isShowingHelp = false

  init() {}

  init(arguments: [String]) throws(UsageError) {
    var remaining = arguments[...]
    while let argument = remaining.popFirst() {
      switch argument {
      case "--format":
        format = try Self.format(Self.value(after: argument, in: &remaining))
      case "--fragment":
        fragmentContext = try Self.value(after: argument, in: &remaining)
      case "--help", "-h":
        isShowingHelp = true
      case "--scripting":
        isScriptingEnabled = try Self.scripting(Self.value(after: argument, in: &remaining))
      default:
        try readInputPath(argument)
      }
    }
  }

  private mutating func readInputPath(_ argument: String) throws(UsageError) {
    if argument.hasPrefix("-"), argument != "-" {
      throw UsageError(message: "unknown option \(argument)")
    }
    guard inputPath == nil else { throw UsageError(message: "only one file can be given") }
    inputPath = argument
  }

  private static func value(
    after option: String,
    in remaining: inout ArraySlice<String>
  ) throws(UsageError) -> String {
    guard let value = remaining.popFirst() else {
      throw UsageError(message: "\(option) needs a value")
    }
    return value
  }

  private static func format(_ value: String) throws(UsageError) -> Format {
    switch value {
    case "html5lib": .html5lib
    case "outline": .outline
    default: throw UsageError(message: "unknown format \(value)")
    }
  }

  private static func scripting(_ value: String) throws(UsageError) -> Bool {
    switch value {
    case "off": false
    case "on": true
    default: throw UsageError(message: "--scripting takes on or off, not \(value)")
    }
  }
}
