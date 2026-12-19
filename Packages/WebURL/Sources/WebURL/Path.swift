import Infra

extension WebURL {
  /// A URL path. https://url.spec.whatwg.org/#url-path
  public enum Path: Sendable, Hashable {
    /// An opaque path: one string that is not split into segments, as in
    /// `mailto:someone@example.com` or `data:text/plain,hello`.
    case opaque(String)

    /// A list of percent-encoded segments. `/a/b/` is `["a", "b", ""]`.
    case segments([String])

    /// The path as it appears in a URL: an opaque path as it is, a list with
    /// `/` before every segment.
    /// https://url.spec.whatwg.org/#url-path-serializer
    public var serialized: String {
      switch self {
      case .opaque(let path): path
      case .segments(let segments): segments.map { "/" + $0 }.joined()
      }
    }
  }

  /// The path's segments; an opaque path has none. The parser only writes
  /// this when the path is a list.
  var pathSegments: [String] {
    get {
      if case .segments(let segments) = path { segments } else { [] }
    }
    set {
      path = .segments(newValue)
    }
  }

  /// https://url.spec.whatwg.org/#shorten-a-urls-path
  mutating func shortenPath() {
    var segments = pathSegments
    if scheme == "file", segments.count == 1, WindowsDriveLetter().isNormalized(segments[0]) {
      return
    }
    if !segments.isEmpty {
      segments.removeLast()
    }
    pathSegments = segments
  }
}

/// https://url.spec.whatwg.org/#windows-drive-letter
struct WindowsDriveLetter: Sendable {
  /// Two code points: an ASCII letter, then `:` or `|`.
  func matches(_ string: some StringProtocol) -> Bool {
    let scalars = Array(string.unicodeScalars)
    return scalars.count == 2 && scalars[0].isASCIIAlpha && (scalars[1] == ":" || scalars[1] == "|")
  }

  /// A Windows drive letter whose second code point is `:`.
  func isNormalized(_ string: some StringProtocol) -> Bool {
    matches(string) && string.unicodeScalars.last == ":"
  }

  /// https://url.spec.whatwg.org/#start-with-a-windows-drive-letter
  func isPrefix(of scalars: ArraySlice<Unicode.Scalar>) -> Bool {
    let scalars = Array(scalars.prefix(3))
    guard scalars.count >= 2, scalars[0].isASCIIAlpha else { return false }
    guard scalars[1] == ":" || scalars[1] == "|" else { return false }
    return scalars.count == 2 || ["/", "\\", "?", "#"].contains(scalars[2])
  }
}
