import FormEncoding

/// `url/urlsearchparams-size.any.js`. Not ported: the two subtests that
/// read the size of a URL's `searchParams`, which need the link to a URL.
enum URLSearchParamsSizeSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-size.any.js",
    upstreamTotal: 4,
    subtests: [
      WPTSubtest("URLSearchParams's size and deletion") {
        var params = URLSearchParams("a=1&b=2&a=3")
        let parsed = params.size == 3
        params.delete(name: "a")
        return parsed && params.size == 1
      },
      WPTSubtest("URLSearchParams's size and addition") {
        var params = URLSearchParams("a=1&b=2&a=3")
        let parsed = params.size == 3
        params.append(name: "b", value: "4")
        return parsed && params.size == 4
      },
    ]
  )
}
