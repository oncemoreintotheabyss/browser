import FormEncoding

/// `url/urlsearchparams-get.any.js`, all of it.
enum URLSearchParamsGetSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-get.any.js",
    upstreamTotal: 2,
    subtests: [
      WPTSubtest("Get basics") {
        let params = URLSearchParams("a=b&c=d")
        return params.get("a") == "b" && params.get("c") == "d" && params.get("e") == nil
          && URLSearchParams("a=b&c=d&a=e").get("a") == "b"
          && URLSearchParams("=b&c=d").get("") == "b"
          && URLSearchParams("a=&c=d&a=e").get("a") == ""
      },
      WPTSubtest("More get() basics") {
        let params = URLSearchParams("first=second&third&&")
        return params.has(name: "first") && params.get("first") == "second"
          && params.get("third") == "" && params.get("fourth") == nil
      },
    ]
  )
}
