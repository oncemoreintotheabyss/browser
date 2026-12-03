extension URLParser {
  /// The code points from the pointer to the end of the input.
  private var fromPointer: ArraySlice<Unicode.Scalar> {
    input[max(0, min(pointer, input.count))...]
  }

  /// The base URL, when it is a `file:` URL.
  private var fileBase: WebURL? {
    base?.scheme == "file" ? base : nil
  }

  /// https://url.spec.whatwg.org/#file-state
  mutating func runFileState(_ scalar: Unicode.Scalar?) -> Step {
    url.scheme = "file"
    url.host = .empty
    if scalar == "/" || scalar == "\\" {
      state = .fileSlash
      return .proceed
    }
    guard let fileBase else {
      state = .path
      pointer -= 1
      return .proceed
    }

    url.host = fileBase.host
    url.path = fileBase.path
    url.query = fileBase.query
    if scalar == "?" {
      url.query = ""
      state = .query
    } else if scalar == "#" {
      url.fragment = ""
      state = .fragment
    } else if scalar != nil {
      url.query = nil
      if WindowsDriveLetter().isPrefix(of: fromPointer) {
        url.path = .segments([])
      } else {
        url.shortenPath()
      }
      state = .path
      pointer -= 1
    }
    return .proceed
  }

  /// https://url.spec.whatwg.org/#file-slash-state
  mutating func runFileSlashState(_ scalar: Unicode.Scalar?) -> Step {
    if scalar == "/" || scalar == "\\" {
      state = .fileHost
      return .proceed
    }
    if let fileBase {
      url.host = fileBase.host
      let driveLetter = WindowsDriveLetter()
      let baseDrive = fileBase.pathSegments.first.flatMap {
        driveLetter.isNormalized($0) ? $0 : nil
      }
      if let baseDrive, !driveLetter.isPrefix(of: fromPointer) {
        url.pathSegments.append(baseDrive)
      }
    }
    state = .path
    pointer -= 1
    return .proceed
  }

  /// https://url.spec.whatwg.org/#file-host-state
  mutating func runFileHostState(_ scalar: Unicode.Scalar?) -> Step {
    guard isEndOfComponent(scalar) || scalar == "\\" else {
      if let scalar {
        buffer.unicodeScalars.append(scalar)
      }
      return .proceed
    }

    pointer -= 1
    if stateOverride == nil, WindowsDriveLetter().matches(buffer) {
      // Not a host after all: the buffer is kept and used in the path state.
      state = .path
      return .proceed
    }
    if buffer.isEmpty {
      url.host = .empty
    } else {
      guard let host = HostParser().parse(buffer, isOpaque: false) else { return .failure }
      url.host = host == .domain("localhost") ? .empty : host
    }
    if stateOverride != nil {
      return .finished
    }
    buffer = ""
    state = .pathStart
    return .proceed
  }
}
