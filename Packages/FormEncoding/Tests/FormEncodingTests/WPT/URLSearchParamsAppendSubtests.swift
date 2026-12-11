import FormEncoding

/// `url/urlsearchparams-append.any.js`, all of it.
enum URLSearchParamsAppendSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-append.any.js",
    upstreamTotal: 4,
    subtests: [
      WPTSubtest("Append same name") {
        var params = URLSearchParams()
        params.append(name: "a", value: "b")
        let first = params.serialized == "a=b"
        params.append(name: "a", value: "b")
        let second = params.serialized == "a=b&a=b"
        params.append(name: "a", value: "c")
        return first && second && params.serialized == "a=b&a=b&a=c"
      },
      WPTSubtest("Append empty strings") {
        var params = URLSearchParams()
        params.append(name: "", value: "")
        let first = params.serialized == "="
        params.append(name: "", value: "")
        return first && params.serialized == "=&="
      },
      WPTSubtest("Append null") {
        var params = URLSearchParams()
        params.append(name: "null", value: "null")
        let first = params.serialized == "null=null"
        params.append(name: "null", value: "null")
        return first && params.serialized == "null=null&null=null"
      },
      WPTSubtest("Append multiple") {
        var params = URLSearchParams()
        params.append(name: "first", value: "1")
        params.append(name: "second", value: "2")
        params.append(name: "third", value: "")
        params.append(name: "first", value: "10")
        let before =
          params.has(name: "first") && params.get("first") == "1"
          && params.get("second") == "2" && params.get("third") == ""
        params.append(name: "first", value: "10")
        return before && params.get("first") == "1"
      },
    ]
  )
}
