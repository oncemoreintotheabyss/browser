import FormEncoding

/// `url/urlsearchparams-delete.any.js`. Not ported: the four subtests that
/// delete through a URL's `searchParams`, which need the link to a URL.
enum URLSearchParamsDeleteSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-delete.any.js",
    upstreamTotal: 8,
    subtests: [
      WPTSubtest("Delete basics") {
        deleting("a", from: "a=b&c=d") == "c=d"
          && deleting("a", from: "a=a&b=b&a=a&c=c") == "b=b&c=c"
          && deleting("", from: "a=a&=&b=b&c=c") == "a=a&b=b&c=c"
          && deleting("null", from: "a=a&null=null&b=b") == "a=a&b=b"
          && deleting("undefined", from: "a=a&undefined=undefined&b=b") == "a=a&b=b"
      },
      WPTSubtest("Deleting appended multiple") {
        var params = URLSearchParams()
        params.append(name: "first", value: "1")
        let appended = params.has(name: "first") && params.get("first") == "1"
        params.delete(name: "first")
        let deleted = !params.has(name: "first")
        params.append(name: "first", value: "1")
        params.append(name: "first", value: "10")
        params.delete(name: "first")
        return appended && deleted && !params.has(name: "first")
      },
      WPTSubtest("Two-argument delete()") {
        var params = URLSearchParams()
        params.append(name: "a", value: "b")
        params.append(name: "a", value: "c")
        params.append(name: "a", value: "d")
        params.delete(name: "a", value: "c")
        return params.serialized == "a=b&a=d"
      },
      WPTSubtest("Two-argument delete() respects undefined as second arg") {
        var params = URLSearchParams()
        params.append(name: "a", value: "b")
        params.append(name: "a", value: "c")
        params.append(name: "b", value: "c")
        params.append(name: "b", value: "d")
        params.delete(name: "b", value: "c")
        params.delete(name: "a", value: nil)
        return params.serialized == "b=d"
      },
    ]
  )

  private static func deleting(_ name: String, from query: String) -> String {
    var params = URLSearchParams(query)
    params.delete(name: name)
    return params.serialized
  }
}
