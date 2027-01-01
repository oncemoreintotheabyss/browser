import ScriptEngineInterface

/// wptserve's pipes that change a file's headers: the functions a request's `pipe` parameter
/// names, such as `header(X-Name,value,True)|header(X-Other,value)`, applied in order. The
/// `sub` pipe is `ServerSubstitutions`'; any other is ignored.
///
/// https://web-platform-tests.org/writing-tests/server-pipes.html
struct ServerPipes {
  private struct Function {
    var name = ""
    var arguments: [String] = []
  }

  private let functions: [Function]

  /// The pipes of `pipeline`, the parameter's value.
  init(_ pipeline: String) {
    functions = Self.functions(in: pipeline)
  }

  /// `headers` with each `header(name,value,append)` applied: added when `append` is true, in
  /// place of every header of that name otherwise.
  func applied(to headers: [HeaderEntry]) -> [HeaderEntry] {
    functions.reduce(into: headers) { headers, function in
      guard function.name == "header", function.arguments.count >= 2 else { return }
      let header = HeaderEntry(name: function.arguments[0], value: function.arguments[1])
      let appends = function.arguments.dropFirst(2).first.map {
        ["true", "1"].contains($0.lowercased())
      }
      if appends != true {
        headers.removeAll { $0.name.lowercased() == header.name.lowercased() }
      }
      headers.append(header)
    }
  }

  /// wptserve's `PipeTokenizer`: functions between `|`, the arguments of each between `(` and
  /// `)`, apart by `,`, where a `\` takes the next character as it is, or as an escape.
  private static func functions(in pipeline: String) -> [Function] {
    let escapes: [Character: Character] = ["n": "\n", "r": "\r", "t": "\t"]
    var functions: [Function] = []
    var current = Function()
    var isInArguments = false
    var characters = pipeline.makeIterator()
    while let character = characters.next() {
      switch (isInArguments, character) {
      case (false, "("):
        isInArguments = true
        current.arguments = [""]
      case (false, "|"):
        functions.append(current)
        current = Function()
      case (false, _):
        current.name.append(character)
      case (true, ")"):
        isInArguments = false
      case (true, ","):
        current.arguments.append("")
      case (true, "\\"):
        guard let escaped = characters.next() else { break }
        current.arguments[current.arguments.count - 1].append(escapes[escaped] ?? escaped)
      case (true, _):
        current.arguments[current.arguments.count - 1].append(character)
      }
    }
    return functions + [current]
  }
}
