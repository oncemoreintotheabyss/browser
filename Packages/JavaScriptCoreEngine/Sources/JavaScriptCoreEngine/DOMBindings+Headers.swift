import ScriptEngineInterface

/// Native functions behind the `Headers` class: the page's ``FetchHeaderRules`` answer the
/// Fetch Standard's questions, and `Bindings/Headers.js` keeps the list and the guard. A
/// list crosses as one flat array of strings, name then value for each header.
///
/// https://fetch.spec.whatwg.org/#headers-class
extension DOMBindings {
  func installHeaderFunctions() {
    define("hasHeaderRules") { [unowned self] _ in .boolean(self.host.headerRules != nil) }
    define("isHeaderName") { [unowned self] arguments in
      .boolean(self.host.headerRules?.isName(arguments.string(0)) ?? false)
    }
    define("isHeaderValue") { [unowned self] arguments in
      .boolean(self.host.headerRules?.isValue(arguments.string(0)) ?? false)
    }
    define("normalizeHeaderValue") { [unowned self] arguments in
      .string(self.host.headerRules?.normalize(arguments.string(0)))
    }
    define("isForbiddenRequestHeader") { [unowned self] arguments in
      .boolean(self.host.headerRules?.isForbiddenRequestHeader(Self.header(arguments)) ?? false)
    }
    define("isForbiddenResponseHeaderName") { [unowned self] arguments in
      .boolean(self.host.headerRules?.isForbiddenResponseHeaderName(arguments.string(0)) ?? false)
    }
    define("isNoCORSSafelistedRequestHeader") { [unowned self] arguments in
      let header = Self.header(arguments)
      return .boolean(self.host.headerRules?.isNoCORSSafelistedRequestHeader(header) ?? false)
    }
    define("isNoCORSSafelistedRequestHeaderName") { [unowned self] arguments in
      let name = arguments.string(0)
      return .boolean(self.host.headerRules?.isNoCORSSafelistedRequestHeaderName(name) ?? false)
    }
    define("isPrivilegedNoCORSRequestHeaderName") { [unowned self] arguments in
      let name = arguments.string(0)
      return .boolean(self.host.headerRules?.isPrivilegedNoCORSRequestHeaderName(name) ?? false)
    }
    define("headerListGet") { [unowned self] arguments in
      let list = Self.headerList(arguments.strings(0))
      return .string(self.host.headerRules?.combinedValue(of: arguments.string(1), in: list))
    }
    // The length a flat header list gives its body, or -1 when it gives none.
    define("headerListExtractLength") { [unowned self] arguments in
      let list = Self.headerList(arguments.strings(0))
      return .number(self.host.headerRules?.extractedLength(from: list) ?? -1)
    }
    define("headerListSortAndCombine") { [unowned self] arguments in
      let list = Self.headerList(arguments.strings(0))
      let combined = self.host.headerRules?.sortedAndCombined(list) ?? []
      return .strings(combined.flatMap { [$0.name, $0.value] })
    }
  }

  private static func header(_ arguments: NativeArguments) -> HeaderEntry {
    HeaderEntry(name: arguments.string(0), value: arguments.string(1))
  }

  private static func headerList(_ flat: [String]) -> [HeaderEntry] {
    stride(from: 0, to: flat.count - 1, by: 2).map {
      HeaderEntry(name: flat[$0], value: flat[$0 + 1])
    }
  }
}
