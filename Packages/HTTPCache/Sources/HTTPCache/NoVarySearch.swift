import FormEncoding
import WebSecurity

/// A response's `No-Vary-Search`: the query parameters and parameter order it does not vary
/// on, so that a request whose URL differs only in those may be given it. A value that is not
/// understood is the default, which compares queries exactly.
///
/// The parsing is WICG's, which the tentative web-platform-tests check: `params` may be a
/// boolean, and `except` is read only beside `params` that is true. The IETF draft since takes
/// `params` only as a list and reads `except` on its own.
///
/// https://httpwg.org/http-extensions/draft-ietf-httpbis-no-vary-search.html
struct NoVarySearch: Equatable {
  /// Which parameters are compared.
  enum Parameters: Equatable {
    /// Every parameter but these.
    case allExcept(ignored: [String])
    /// Only these.
    case only([String])
  }

  var parameters = Parameters.allExcept(ignored: [])
  var isKeyOrderSignificant = true

  /// Whether it compares queries exactly.
  var isDefault: Bool { self == NoVarySearch() }

  init() {}

  /// "Obtain a URL search variance" from a `No-Vary-Search` field value: parsed as a
  /// structured field dictionary, the default when it is absent or does not parse.
  init(_ fieldValue: String?) {
    guard let fieldValue, let dictionary = StructuredField.Dictionary(parsing: fieldValue),
      let parsed = Self(dictionary)
    else { return }
    self = parsed
  }

  /// Nil for a dictionary whose known keys have values not allowed, which makes the default.
  /// Other keys are ignored.
  private init?(_ dictionary: StructuredField.Dictionary) {
    if let keyOrder = dictionary["key-order"] {
      guard let ignoresKeyOrder = Self.boolean(keyOrder) else { return nil }
      isKeyOrderSignificant = !ignoresKeyOrder
    }
    if let params = dictionary["params"] {
      if let ignoresAll = Self.boolean(params) {
        if ignoresAll { parameters = .only([]) }
      } else {
        guard let names = Self.strings(params) else { return nil }
        parameters = .allExcept(ignored: names.map(Self.parsedKey))
      }
    }
    if let except = dictionary["except"] {
      guard parameters == .only([]), let names = Self.strings(except) else { return nil }
      parameters = .only(names.map(Self.parsedKey))
    }
  }

  private static func boolean(_ member: StructuredField.Member) -> Bool? {
    guard case .item(let item) = member, case .boolean(let value) = item.value else { return nil }
    return value
  }

  private static func strings(_ member: StructuredField.Member) -> [String]? {
    guard case .innerList(let list) = member else { return nil }
    var strings: [String] = []
    for item in list.items {
      guard case .string(let string) = item.value else { return nil }
      strings.append(string)
    }
    return strings
  }

  /// "Parse a key": decoded as a name in a query is, `+` as a space and then percent-decoded.
  /// `&`, `=`, and `?` are escaped first, so the query parser keeps the whole key as one name.
  private static func parsedKey(_ key: String) -> String {
    let escaped = key.replacing("&", with: "%26").replacing("=", with: "%3D")
      .replacing("?", with: "%3F")
    return URLSearchParams(escaped).list.first?.name ?? ""
  }

  /// "Equivalent modulo search variance": two serialized URLs without fragments are the same
  /// up to their queries, and their queries' parameters are the same once the ignored ones are
  /// left out, in the same order unless key order is ignored.
  func isEquivalent(_ first: String, _ second: String) -> Bool {
    let (firstBase, firstQuery) = Self.split(first)
    let (secondBase, secondQuery) = Self.split(second)
    guard firstBase == secondBase else { return false }
    if isDefault { return firstQuery == secondQuery }
    let firstPairs = comparedPairs(firstQuery)
    let secondPairs = comparedPairs(secondQuery)
    return firstPairs.count == secondPairs.count
      && zip(firstPairs, secondPairs).allSatisfy { $0.name == $1.name && $0.value == $1.value }
  }

  /// The URL before its query, and its query, nil when it has none. A serialized URL's first
  /// `?` starts its query: earlier ones are percent-encoded.
  private static func split(_ url: String) -> (base: Substring, query: Substring?) {
    guard let mark = url.firstIndex(of: "?") else { return (url[...], nil) }
    return (url[..<mark], url[url.index(after: mark)...])
  }

  /// The query's parameters that are compared, sorted by name when key order is ignored.
  private func comparedPairs(_ query: Substring?) -> [URLSearchParams.Pair] {
    var parameters = URLSearchParams(query.map { "?" + $0 } ?? "")
    if !isKeyOrderSignificant { parameters.sort() }
    return parameters.list.filter { pair in
      switch self.parameters {
      case .allExcept(let ignored): !ignored.contains(pair.name)
      case .only(let compared): compared.contains(pair.name)
      }
    }
  }
}
