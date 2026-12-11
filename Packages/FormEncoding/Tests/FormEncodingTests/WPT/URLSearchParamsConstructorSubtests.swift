import FormEncoding

/// `url/urlsearchparams-constructor.any.js`. Not ported: the subtests that
/// construct from `DOMException`, `FormData`, a record, a custom iterator,
/// or sequences of the wrong length, and the prototype check, which are all
/// about the JavaScript binding.
enum URLSearchParamsConstructorSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-constructor.any.js",
    upstreamTotal: 32,
    subtests: basics + parsing
  )

  private static let basics = [
    WPTSubtest("Basic URLSearchParams construction") {
      let copy = URLSearchParams(URLSearchParams("a=b").list)
      return URLSearchParams().serialized == "" && URLSearchParams("").serialized == ""
        && URLSearchParams("a=b").serialized == "a=b" && copy.serialized == "a=b"
    },
    WPTSubtest("URLSearchParams constructor, no arguments") {
      URLSearchParams().serialized == ""
    },
    WPTSubtest("URLSearchParams constructor, remove leading \"?\"") {
      URLSearchParams("?a=b").serialized == "a=b"
    },
    WPTSubtest("URLSearchParams constructor, remove only one leading \"?\"") {
      URLSearchParams("??a=b").serialized == "%3Fa=b" && URLSearchParams("?").serialized == ""
        && URLSearchParams("??").serialized == "%3F="
    },
    WPTSubtest("URLSearchParams constructor, string.") {
      let first = URLSearchParams("a=b")
      let second = URLSearchParams("a=b&c")
      let third = URLSearchParams("&a&&& &&&&&a+b=& c&m%c3%b8%c3%b8")
      let fourth = URLSearchParams("id=0&value=%")
      return first.has(name: "a") && !first.has(name: "b")
        && second.has(name: "a") && second.has(name: "c")
        && third.has(name: "a") && third.has(name: "a b") && third.has(name: " ")
        && !third.has(name: "c") && third.has(name: " c") && third.has(name: "møø")
        && fourth.has(name: "id") && fourth.has(name: "value")
        && fourth.get("id") == "0" && fourth.get("value") == "%"
        && URLSearchParams("b=%2sf%2a").get("b") == "%2sf*"
        && URLSearchParams("b=%2%2af%2a").get("b") == "%2*f*"
        && URLSearchParams("b=%%2a").get("b") == "%*"
    },
    WPTSubtest("URLSearchParams constructor, object.") {
      var seed = URLSearchParams("a=b&c=d")
      var params = URLSearchParams(seed.list)
      let copied = params.get("a") == "b" && params.get("c") == "d" && !params.has(name: "d")
      seed.append(name: "e", value: "f")
      params.append(name: "g", value: "h")
      return copied && !params.has(name: "e") && !seed.has(name: "g")
    },
    WPTSubtest("Construct with array with two keys") {
      let pairs = [
        URLSearchParams.Pair(name: "c", value: "x"), URLSearchParams.Pair(name: "a", value: "?"),
      ]
      return URLSearchParams(pairs).listEquals([["c", "x"], ["a", "?"]])
    },
  ]

  /// The subtests that parse one character two ways, in a value and in a
  /// name: as itself, and percent-encoded.
  private static let parsing = [
    parse("Parse +", value: ("a=b+c", "b c"), name: ("a+b=c", "a b")),
    WPTSubtest("Parse encoded +") {
      var params = URLSearchParams()
      params.set(name: "query", value: "+15555555555")
      let reparsed = URLSearchParams(params.serialized)
      return params.serialized == "query=%2B15555555555" && params.get("query") == "+15555555555"
        && reparsed.get("query") == "+15555555555"
    },
    parse("Parse %2B", value: ("a=b%2Bc", "b+c"), name: ("a%2Bb=c", "a+b")),
    WPTSubtest("Parse =") {
      let params = URLSearchParams("=")
      return params.has(name: "") && params.get("") == "" && params.serialized == "="
    },
    parse("Parse space", value: ("a=b c", "b c"), name: ("a b=c", "a b")),
    parse("Parse %20", value: ("a=b%20c", "b c"), name: ("a%20b=c", "a b")),
    parse("Parse \\0", value: ("a=b\u{0}c", "b\u{0}c"), name: ("a\u{0}b=c", "a\u{0}b")),
    parse("Parse %00", value: ("a=b%00c", "b\u{0}c"), name: ("a%00b=c", "a\u{0}b")),
    parse(
      "Parse \u{2384}", value: ("a=b\u{2384}", "b\u{2384}"), name: ("a\u{2384}b=c", "a\u{2384}b")),
    parse(
      "Parse %e2%8e%84", value: ("a=b%e2%8e%84", "b\u{2384}"), name: ("a%e2%8e%84b=c", "a\u{2384}b")
    ),
    parse(
      "Parse \u{1F4A9}",
      value: ("a=b\u{1F4A9}c", "b\u{1F4A9}c"),
      name: ("a\u{1F4A9}b=c", "a\u{1F4A9}b")
    ),
    parse(
      "Parse %f0%9f%92%a9",
      value: ("a=b%f0%9f%92%a9c", "b\u{1F4A9}c"),
      name: ("a%f0%9f%92%a9b=c", "a\u{1F4A9}b")
    ),
  ]

  /// Upstream's pattern: `value.0` gives `a` the value `value.1`, and
  /// `name.0` gives the name `name.1` the value `c`.
  private static func parse(
    _ subtest: String, value: (String, String), name: (String, String)
  ) -> WPTSubtest {
    WPTSubtest(subtest) {
      same(URLSearchParams(value.0).get("a"), value.1)
        && same(URLSearchParams(name.0).get(name.1), "c")
    }
  }
}
