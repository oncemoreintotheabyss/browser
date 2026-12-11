import FormEncoding

/// `url/urlsearchparams-has.any.js`, all of it.
enum URLSearchParamsHasSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-has.any.js",
    upstreamTotal: 4,
    subtests: [
      WPTSubtest("Has basics") {
        let params = URLSearchParams("a=b&c=d")
        return params.has(name: "a") && params.has(name: "c") && !params.has(name: "e")
          && URLSearchParams("a=b&c=d&a=e").has(name: "a")
          && URLSearchParams("=b&c=d").has(name: "")
          && URLSearchParams("null=a").has(name: "null")
      },
      WPTSubtest("has() following delete()") {
        var params = URLSearchParams("a=b&c=d&&")
        params.append(name: "first", value: "1")
        params.append(name: "first", value: "2")
        let before =
          params.has(name: "a") && params.has(name: "c") && params.has(name: "first")
          && !params.has(name: "d")
        params.delete(name: "first")
        return before && !params.has(name: "first")
      },
      WPTSubtest("Two-argument has()") {
        var params = URLSearchParams("a=b&a=d&c&e&")
        let parsed =
          params.has(name: "a", value: "b") && !params.has(name: "a", value: "c")
          && params.has(name: "a", value: "d") && params.has(name: "e", value: "")
        params.append(name: "first", value: "null")
        let appended =
          !params.has(name: "first", value: "") && params.has(name: "first", value: "null")
        params.delete(name: "a", value: "b")
        return parsed && appended && params.has(name: "a", value: "d")
      },
      WPTSubtest("Two-argument has() respects undefined as second arg") {
        let params = URLSearchParams("a=b&a=d&c&e&")
        return params.has(name: "a", value: "b") && !params.has(name: "a", value: "c")
          && params.has(name: "a", value: "d") && params.has(name: "a", value: nil)
      },
    ]
  )
}
