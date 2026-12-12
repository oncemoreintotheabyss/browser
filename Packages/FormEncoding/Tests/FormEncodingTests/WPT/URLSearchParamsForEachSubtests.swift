import FormEncoding

/// `url/urlsearchparams-foreach.any.js`. Ported: the two subtests that walk
/// the list in order, and the five that iterate a URL's `searchParams`,
/// through `LinkedURL`. Not ported: the one that checks the callback's third
/// argument, which is the binding's.
enum URLSearchParamsForEachSubtests {
  static let file = WPTFile(
    name: "urlsearchparams-foreach.any.js",
    upstreamTotal: 8,
    subtests: unlinked + linked
  )

  private static let linked = [
    WPTSubtest("For-of Check") {
      guard var url = LinkedURL("http://a.b/c?a=1&b=2&c=3&d=4") else { return false }
      var seen: [[String]] = []
      url.forOf { url, pair in
        url.setSearch("x=1&y=2&z=3")
        seen.append([pair.name, pair.value])
      }
      return seen == [["a", "1"], ["y", "2"], ["z", "3"]]
    },
    WPTSubtest("empty") {
      guard var url = LinkedURL("http://a.b/c") else { return false }
      var steps = 0
      url.forOf { _, _ in steps += 1 }
      return steps == 0
    },
    WPTSubtest("delete next param during iteration") {
      guard var url = LinkedURL("http://localhost/query?param0=0&param1=1&param2=2") else {
        return false
      }
      var seen: [[String]] = []
      url.forOf { url, pair in
        if pair.name == "param0" {
          url.updateSearchParams { $0.delete(name: "param1") }
        }
        seen.append([pair.name, pair.value])
      }
      return seen == [["param0", "0"], ["param2", "2"]]
    },
    WPTSubtest("delete current param during iteration") {
      guard var url = LinkedURL("http://localhost/query?param0=0&param1=1&param2=2") else {
        return false
      }
      var seen: [[String]] = []
      url.forOf { url, pair in
        if pair.name == "param0" {
          url.updateSearchParams { $0.delete(name: "param0") }
        } else {
          seen.append([pair.name, pair.value])
        }
      }
      return seen == [["param2", "2"]]
    },
    WPTSubtest("delete every param seen during iteration") {
      guard var url = LinkedURL("http://localhost/query?param0=0&param1=1&param2=2") else {
        return false
      }
      var seen: [String] = []
      url.forOf { url, pair in
        seen.append(pair.name)
        url.updateSearchParams { $0.delete(name: pair.name) }
      }
      return seen == ["param0", "param2"] && url.searchParams.serialized == "param1=1"
    },
  ]

  private static let unlinked = [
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
}
