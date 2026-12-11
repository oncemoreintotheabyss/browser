import FormEncoding

/// `url/urlsearchparams-getall.any.js`, all of it.
enum URLSearchParamsGetAllSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-getall.any.js",
    upstreamTotal: 2,
    subtests: [
      WPTSubtest("getAll() basics") {
        let params = URLSearchParams("a=b&c=d")
        return params.getAll("a") == ["b"] && params.getAll("c") == ["d"]
          && params.getAll("e").isEmpty
          && URLSearchParams("a=b&c=d&a=e").getAll("a") == ["b", "e"]
          && URLSearchParams("=b&c=d").getAll("") == ["b"]
          && URLSearchParams("a=&c=d&a=e").getAll("a") == ["", "e"]
      },
      WPTSubtest("getAll() multiples") {
        var params = URLSearchParams("a=1&a=2&a=3&a")
        let before = params.has(name: "a") && params.getAll("a") == ["1", "2", "3", ""]
        params.set(name: "a", value: "one")
        return before && params.get("a") == "one" && params.getAll("a") == ["one"]
      },
    ]
  )
}
