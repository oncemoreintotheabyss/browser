import Testing

@testable import Fetch

/// Header lists and header classes. Cases marked with an upstream file are ported from
/// web-platform-tests' `fetch/api/headers/` at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78,
/// at the header list level that the `Headers` class sits on.
@Suite struct HeaderListTests {
  @Test(
    arguments: [
      (["5"], 5), (["5", "5"], 5), (["5, 5"], 5), (["5", "6"], nil), (["five"], nil), ([], nil),
    ] as [([String], Int?)])
  func extractsTheLengthThatEveryContentLengthAgreesOn(values: [String], length: Int?) {
    let headers = HeaderList(values.map { Header(name: "Content-Length", value: $0) })
    #expect(headers.extractedLength == length)
  }

  /// `headers-combine.any.js`: "get" joins values with ", "; append and set.
  @Test func combinesValues() {
    var list: HeaderList = [
      ("single", "singleValue"), ("double", "doubleValue1"), ("double", "doubleValue2"),
    ]
    #expect(list.get("single") == "singleValue")
    #expect(list.get("DOUBLE") == "doubleValue1, doubleValue2")
    list.append(name: "double", value: "newSingleValue")
    #expect(list.get("double") == "doubleValue1, doubleValue2, newSingleValue")
    list.set(name: "double", value: "set")
    #expect(list.get("double") == "set")
    #expect(list.headers.count == 2)
    list.delete("Double")
    #expect(!list.contains("double"))
  }

  /// `headers-combine.any.js`: iteration is sorted and combined.
  @Test func sortsAndCombines() {
    let list: HeaderList = [
      ("2", "a"), ("1", "b"), ("2", "b"), ("Set-Cookie", "x"), ("set-cookie", "y"),
    ]
    let sorted = list.sortedAndCombined().map { [$0.name, $0.value] }
    #expect(sorted == [["1", "b"], ["2", "a, b"], ["set-cookie", "x"], ["set-cookie", "y"]])
  }

  /// `headers-casing.any.js`: a name keeps the casing of its first header.
  @Test func keepsTheFirstCasing() {
    var list = HeaderList()
    list.append(name: "THIS-is-A-test", value: "1")
    list.append(name: "this-IS-a-TEST", value: "2")
    #expect(list.headers.map(\.name) == ["THIS-is-A-test", "THIS-is-A-test"])
  }

  /// `headers-normalize.any.js`: values lose leading and trailing HTTP whitespace only.
  @Test func normalizesValues() {
    #expect(Header.normalize(" space ") == "space")
    #expect(Header.normalize("\r\n\tnewLine") == "newLine")
    #expect(Header.normalize("\t\u{0C}\tnewLine\n") == "\u{0C}\tnewLine")
    #expect(Header.normalize("newLine\u{A0}") == "newLine\u{A0}")
  }

  /// `headers-errors.any.js` and `header-values.any.js`: names are tokens; values have no NUL,
  /// CR, or LF, and no leading or trailing tab or space.
  @Test func validatesNamesAndValues() {
    #expect(!Header.isName("invalidĀ"))
    #expect(!Header.isName(""))
    #expect(!Header.isName("name with space"))
    #expect(!Header.isName("trailing-space "))
    #expect(Header.isName("!#$%&'*+-.^_`|~"))
    #expect(!Header.isValue("a\0b"))
    #expect(!Header.isValue("a\nb"))
    #expect(!Header.isValue(" a"))
    #expect(Header.isValue("\u{FF}"))
    #expect(!Header.isValue("\u{100}"))
  }

  @Test func splitsValuesOutsideQuotes() {
    #expect(HeaderValueSplitter.split("nosniff,") == ["nosniff", ""])
    #expect(HeaderValueSplitter.split("text/html;\", x/x") == ["text/html;\", x/x"])
    #expect(HeaderValueSplitter.split("x/x;test=\"hi\",y/y") == ["x/x;test=\"hi\"", "y/y"])
    #expect(HeaderValueSplitter.split("x / x,,,1") == ["x / x", "", "", "1"])
    #expect(HeaderValueSplitter.split("\"1,2\", 3") == ["\"1,2\"", "3"])
  }

  @Test func forbidsRequestHeadersTheUserAgentOwns() {
    #expect(Header(name: "Referer", value: "x").isForbiddenRequestHeader)
    #expect(Header(name: "Sec-Fetch-Mode", value: "x").isForbiddenRequestHeader)
    #expect(Header(name: "proxy-authorization", value: "x").isForbiddenRequestHeader)
    #expect(Header(name: "X-HTTP-Method-Override", value: "GET, trace").isForbiddenRequestHeader)
    #expect(!Header(name: "X-HTTP-Method-Override", value: "PATCH").isForbiddenRequestHeader)
    #expect(!Header(name: "Accept", value: "*/*").isForbiddenRequestHeader)
  }

  @Test func safelistsSimpleRequestHeaders() {
    #expect(
      Header(name: "Content-Type", value: "text/plain;charset=UTF-8").isCORSSafelistedRequestHeader)
    #expect(!Header(name: "Content-Type", value: "application/json").isCORSSafelistedRequestHeader)
    #expect(!Header(name: "Accept", value: "a(b)").isCORSSafelistedRequestHeader)
    #expect(Header(name: "Range", value: "bytes=0-500").isCORSSafelistedRequestHeader)
    #expect(!Header(name: "Range", value: "bytes=-500").isCORSSafelistedRequestHeader)
    let list: HeaderList = [("X-Custom", "1"), ("Accept", "*/*"), ("x-custom", "2")]
    #expect(list.corsUnsafeRequestHeaderNames == ["x-custom"])
  }

  @Test func normalizesAndClassifiesMethods() {
    #expect(Method(normalizing: "post")?.rawValue == "POST")
    #expect(Method(normalizing: "patch")?.rawValue == "patch")
    #expect(Method(normalizing: "bad method") == nil)
    #expect(Method("track").isForbidden)
    #expect(Method.head.isCORSSafelisted)
  }
}
