import Foundation

@testable import Fetch

/// The one wptserve pipe the ported tests use on a static file, `pipe=header(name,value)`,
/// which sets a header of the response, replacing any of the same name (with a third
/// argument, appends it). Read as wptserve's `PipeTokenizer` reads it: calls separated by `|`
/// or simply following each other, arguments by `,`, and `\` escaping the next character. A
/// value's surrounding spaces are dropped, as reading it off the wire does.
enum WPTPipe {
  static func apply(_ query: String, to response: inout Response) {
    let parameters = WPTRedirect.queryParameters(query)
    guard let pipe = parameters.first(where: { $0.name == "pipe" })?.value else { return }
    for call in calls(in: pipe) where call.function == "header" && call.arguments.count >= 2 {
      let name = call.arguments[0]
      let value = call.arguments[1].trimmingCharacters(in: [" ", "\t"])
      if call.arguments.count > 2 {
        response.headerList.append(name: name, value: value)
      } else {
        response.headerList.set(name: name, value: value)
      }
    }
  }

  /// The code of a `status(code)` call, which a file served whole takes as its status.
  static func status(in query: String) -> Int? {
    let parameters = WPTRedirect.queryParameters(query)
    guard let pipe = parameters.first(where: { $0.name == "pipe" })?.value else { return nil }
    let call = calls(in: pipe).last { $0.function == "status" }
    return call?.arguments.first.flatMap { Int($0) }
  }

  /// The function calls in a pipe, each with its arguments.
  static func calls(in pipe: String) -> [(function: String, arguments: [String])] {
    var calls: [(function: String, arguments: [String])] = []
    var characters = pipe.makeIterator()
    var function = ""
    while let character = characters.next() {
      switch character {
      case "|":
        if !function.isEmpty { calls.append((function, [])) }
        function = ""
      case "(":
        calls.append((function, arguments(from: &characters)))
        function = ""
      default:
        function.append(character)
      }
    }
    if !function.isEmpty { calls.append((function, [])) }
    return calls
  }

  /// The arguments up to the closing `)`.
  private static func arguments(from characters: inout String.Iterator) -> [String] {
    var arguments: [String] = []
    var argument = ""
    while let character = characters.next() {
      switch character {
      case "\\":
        if let escaped = characters.next() { argument.append(escaped) }
      case ",":
        arguments.append(argument)
        argument = ""
      case ")":
        arguments.append(argument)
        return arguments
      default:
        argument.append(character)
      }
    }
    arguments.append(argument)
    return arguments
  }
}
