import FormEncoding

/// `url/urlsearchparams-size.any.js`, every subtest. The two that read the
/// size of a URL's `searchParams` go through `LinkedURL`.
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
      WPTSubtest("URLSearchParams's size when obtained from a URL") {
        guard var url = LinkedURL("http://localhost/query?a=1&b=2&a=3") else { return false }
        let parsed = url.searchParams.size == 3
        url.updateSearchParams { $0.delete(name: "a") }
        let deleted = url.searchParams.size == 1
        url.updateSearchParams { $0.append(name: "b", value: "4") }
        return parsed && deleted && url.searchParams.size == 2
      },
      WPTSubtest("URLSearchParams's size when obtained from a URL and using .search") {
        guard var url = LinkedURL("http://localhost/query?a=1&b=2&a=3") else { return false }
        let parsed = url.searchParams.size == 3
        url.setSearch("?")
        return parsed && url.searchParams.size == 0
      },
    ]
  )
}
