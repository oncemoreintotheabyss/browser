import FormEncoding

/// `url/urlsearchparams-set.any.js`, all of it.
enum URLSearchParamsSetSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-set.any.js",
    upstreamTotal: 2,
    subtests: [
      WPTSubtest("Set basics") {
        var first = URLSearchParams("a=b&c=d")
        first.set(name: "a", value: "B")
        var second = URLSearchParams("a=b&c=d&a=e")
        second.set(name: "a", value: "B")
        let replaced = second.serialized == "a=B&c=d"
        second.set(name: "e", value: "f")
        return first.serialized == "a=B&c=d" && replaced && second.serialized == "a=B&c=d&e=f"
      },
      WPTSubtest("URLSearchParams.set") {
        var params = URLSearchParams("a=1&a=2&a=3")
        let parsed = params.has(name: "a") && params.get("a") == "1"
        params.set(name: "first", value: "4")
        let unchanged = params.has(name: "a") && params.get("a") == "1"
        params.set(name: "a", value: "4")
        return parsed && unchanged && params.has(name: "a") && params.get("a") == "4"
      },
    ]
  )
}
