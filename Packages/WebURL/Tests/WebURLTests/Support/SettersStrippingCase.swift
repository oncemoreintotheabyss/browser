import WebURL

/// One subtest of upstream's `url-setters-stripping.any.js`: set one
/// attribute of a fresh URL, then compare that attribute and `href`.
struct SettersStrippingCase {
  var name: String
  var scheme: String
  var attribute: WritableKeyPath<WebURL.Attributes, String>
  var input: String
  var expectedAttribute: String
  var expectedURL: SettersStrippingURL

  func passes() -> Bool {
    guard var url = WebURL(SettersStrippingURL(scheme: scheme).serialized) else { return false }
    url.attributes[keyPath: attribute] = input
    return url.attributes[keyPath: attribute] == expectedAttribute
      && url.attributes.href == expectedURL.serialized
  }
}

/// Upstream's `urlString`: a URL with every component set, each of which a
/// subtest may replace.
struct SettersStrippingURL {
  var scheme: String
  var username = "username"
  var password = "password"
  var host = "host"
  var port = "8000"
  var pathname = "path"
  var search = "query"
  var hash = "fragment"

  var serialized: String {
    "\(scheme)://\(username):\(password)@\(host):\(port)/\(pathname)?\(search)#\(hash)"
  }
}
