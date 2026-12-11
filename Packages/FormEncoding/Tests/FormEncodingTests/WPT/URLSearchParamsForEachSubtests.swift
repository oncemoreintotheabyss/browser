import FormEncoding

/// `url/urlsearchparams-foreach.any.js`. Ported: the two subtests that walk
/// the list in order. Not ported: the five that iterate a URL's
/// `searchParams` while changing it, which need the link to a URL and a
/// live iterator, and the one that checks the callback's third argument.
enum URLSearchParamsForEachSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-foreach.any.js",
    upstreamTotal: 8,
    subtests: [
      WPTSubtest("ForEach Check") {
        let params = URLSearchParams("a=1&b=2&c=3")
        return params.list.map(\.name) == ["a", "b", "c"]
          && params.list.map(\.value) == ["1", "2", "3"]
      },
      WPTSubtest("keys(), values() and entries()") {
        let params = URLSearchParams("a=1&b=2&c=3")
        return params.list.map(\.name) == ["a", "b", "c"]
          && params.list.map(\.value) == ["1", "2", "3"]
          && params.listEquals([["a", "1"], ["b", "2"], ["c", "3"]])
      },
    ]
  )
}
