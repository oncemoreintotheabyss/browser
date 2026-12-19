import Infra

/// The basic URL parser: a state machine over the input's code points.
/// https://url.spec.whatwg.org/#concept-basic-url-parser
///
/// The states live in extensions, one file per group, and follow the
/// standard step for step, pointer arithmetic included, so the two can be
/// read side by side. Validation errors are not reported.
struct URLParser {
  /// https://url.spec.whatwg.org/#scheme-start-state and the states after it.
  enum State: Sendable {
    case authority
    case file
    case fileHost
    case fileSlash
    case fragment
    case host
    case hostname
    case noScheme
    case opaquePath
    case path
    case pathOrAuthority
    case pathStart
    case port
    case query
    case relative
    case relativeSlash
    case scheme
    case schemeStart
    case specialAuthorityIgnoreSlashes
    case specialAuthoritySlashes
    case specialRelativeOrAuthority
  }

  /// What one run of a state asks the state machine to do next.
  enum Step: Sendable {
    /// The parser failed.
    case failure
    /// The parser is done before the end of the input. Only happens with a
    /// state override; the standard words it as "return".
    case finished
    /// Carry on with the next code point.
    case proceed
  }

  let input: [Unicode.Scalar]
  let base: WebURL?
  let stateOverride: State?
  /// The standard's encoding; nil means UTF-8.
  let queryEncoding: (any WebURL.QueryEncoding)?

  var url: WebURL
  var state: State
  var buffer = ""
  var atSignSeen = false
  var insideBrackets = false
  var passwordTokenSeen = false
  /// An index into `input`. It can be -1 between runs, when a state steps
  /// back from the first code point.
  var pointer = 0

  /// A parser for a whole URL string, with an optional base URL and an
  /// optional encoding for a special URL's query.
  init(input: String, base: WebURL?, queryEncoding: (any WebURL.QueryEncoding)? = nil) {
    var scalars = Array(input.unicodeScalars)
    while let last = scalars.last, last.isC0ControlOrSpace {
      scalars.removeLast()
    }
    let leadingCount = scalars.prefix(while: \.isC0ControlOrSpace).count
    scalars.removeFirst(leadingCount)
    scalars.removeAll(where: \.isASCIITabOrNewline)

    self.input = scalars
    self.base = base
    stateOverride = nil
    self.queryEncoding = queryEncoding
    url = WebURL()
    state = .schemeStart
  }

  /// A parser that changes one part of an existing URL, as the setters of
  /// the standard's API do: it starts in `stateOverride` and modifies `url`.
  init(input: String, url: WebURL, stateOverride: State) {
    var scalars = Array(input.unicodeScalars)
    scalars.removeAll(where: \.isASCIITabOrNewline)

    self.input = scalars
    base = nil
    self.stateOverride = stateOverride
    queryEncoding = nil
    self.url = url
    state = stateOverride
  }

  /// Runs the state machine. Returns the URL, or nil on failure.
  mutating func run() -> WebURL? {
    while true {
      switch runSchemeOrRelativeState(current) {
      case .failure: return nil
      case .finished: return url
      case .proceed: break
      }
      if pointer == input.count {
        return url
      }
      pointer += 1
    }
  }

  /// The code point at the pointer: `c` in the standard. Nil is the EOF code
  /// point.
  var current: Unicode.Scalar? {
    input.indices.contains(pointer) ? input[pointer] : nil
  }

  /// The code points after the one at the pointer: `remaining` in the standard.
  var remaining: ArraySlice<Unicode.Scalar> {
    input[min(pointer + 1, input.count)...]
  }

  /// Whether `c` ends the authority or a path segment whatever the scheme:
  /// the EOF code point, `/`, `?`, or `#`.
  func isEndOfComponent(_ scalar: Unicode.Scalar?) -> Bool {
    scalar == nil || scalar == "/" || scalar == "?" || scalar == "#"
  }

  /// Whether `c` is a backslash in a special URL, where it acts as a slash.
  func isSpecialBackslash(_ scalar: Unicode.Scalar?) -> Bool {
    url.isSpecial && scalar == "\\"
  }

  // The state dispatch is split in three because the lint rules cap the
  // number of branches in one function. Each function handles its own states
  // and passes the rest on.

  private mutating func runSchemeOrRelativeState(_ scalar: Unicode.Scalar?) -> Step {
    switch state {
    case .noScheme: runNoSchemeState(scalar)
    case .pathOrAuthority: runPathOrAuthorityState(scalar)
    case .relative: runRelativeState(scalar)
    case .relativeSlash: runRelativeSlashState(scalar)
    case .scheme: runSchemeState(scalar)
    case .schemeStart: runSchemeStartState(scalar)
    case .specialRelativeOrAuthority: runSpecialRelativeOrAuthorityState(scalar)
    default: runAuthorityOrFileState(scalar)
    }
  }

  private mutating func runAuthorityOrFileState(_ scalar: Unicode.Scalar?) -> Step {
    switch state {
    case .authority: runAuthorityState(scalar)
    case .file: runFileState(scalar)
    case .fileHost: runFileHostState(scalar)
    case .fileSlash: runFileSlashState(scalar)
    case .host, .hostname: runHostState(scalar)
    case .port: runPortState(scalar)
    case .specialAuthorityIgnoreSlashes: runSpecialAuthorityIgnoreSlashesState(scalar)
    case .specialAuthoritySlashes: runSpecialAuthoritySlashesState(scalar)
    default: runPathOrLaterState(scalar)
    }
  }

  private mutating func runPathOrLaterState(_ scalar: Unicode.Scalar?) -> Step {
    switch state {
    case .fragment: runFragmentState(scalar)
    case .opaquePath: runOpaquePathState(scalar)
    case .path: runPathState(scalar)
    case .pathStart: runPathStartState(scalar)
    case .query: runQueryState(scalar)
    default: .failure  // Unreachable: every other state is handled above.
    }
  }
}
