import FormEncoding

/// `url/urlsearchparams-sort.any.js`, every subtest. The eight "URL parse
/// and sort" subtests and the one that sorts an empty query sort a URL's
/// `searchParams` through `LinkedURL`.
enum URLSearchParamsSortSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-sort.any.js",
    upstreamTotal: 17,
    subtests: cases.map { input, output in
      WPTSubtest("Parse and sort: " + input) {
        var params = URLSearchParams(input)
        params.sort()
        return params.listEquals(output)
      }
    }
      + cases.map { input, output in
        WPTSubtest("URL parse and sort: " + input) {
          guard var url = LinkedURL("?" + input, base: "https://example/") else { return false }
          url.updateSearchParams { $0.sort() }
          return URLSearchParams(url.url.attributes.search).listEquals(output)
        }
      } + [
        WPTSubtest("Sorting non-existent params removes ? from URL") {
          guard var url = LinkedURL("http://example.com/?") else { return false }
          url.updateSearchParams { $0.sort() }
          return url.url.attributes.href == "http://example.com/" && url.url.attributes.search == ""
        }
      ]
  )

  private static let cases: [(String, [[String]])] = [
    ("z=b&a=b&z=a&a=a", [["a", "b"], ["a", "a"], ["z", "b"], ["z", "a"]]),
    (
      "\u{FFFD}=x&\u{FFFC}&\u{FFFD}=a", [["\u{FFFC}", ""], ["\u{FFFD}", "x"], ["\u{FFFD}", "a"]]
    ),
    // 🌈 is greater than ﬃ by code point, but less by code unit.
    ("ﬃ&🌈", [["🌈", ""], ["ﬃ", ""]]),
    ("\u{E9}&e\u{FFFD}&e\u{301}", [["e\u{301}", ""], ["e\u{FFFD}", ""], ["\u{E9}", ""]]),
    (
      "z=z&a=a&z=y&a=b&z=x&a=c&z=w&a=d&z=v&a=e&z=u&a=f&z=t&a=g",
      [
        ["a", "a"], ["a", "b"], ["a", "c"], ["a", "d"], ["a", "e"], ["a", "f"], ["a", "g"],
        ["z", "z"], ["z", "y"], ["z", "x"], ["z", "w"], ["z", "v"], ["z", "u"], ["z", "t"],
      ]
    ),
    (
      "bbb&bb&aaa&aa=x&aa=y", [["aa", "x"], ["aa", "y"], ["aaa", ""], ["bb", ""], ["bbb", ""]]
    ),
    ("z=z&=f&=t&=x", [["", "f"], ["", "t"], ["", "x"], ["z", "z"]]),
    ("a🌈&a💩", [["a🌈", ""], ["a💩", ""]]),
  ]
}
