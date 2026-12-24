import WebURL

@testable import WebSecurity

/// One scenario of web-platform-tests' generated `content-security-policy/gen/` files: the
/// requests a subresource kind makes from a top-level document, each checked by the document's
/// CSP list the way main fetch does, before the request and on each redirect (4.1.2), then on
/// the response (4.1.3). wptserve's hosts and ports are written out.
///
/// A module worker's imports and a worklet's modules are fetched with the document as the
/// fetch client and the worker's or worklet's destination (HTML's "fetch a module worker script
/// graph" and "fetch a worklet script graph"), so the document's list checks them too. An
/// `-import` kind first fetches a same-origin module that imports the target; an
/// `-import-data` kind first fetches a `data:` module that does.
///
/// https://github.com/web-platform-tests/wpt/blob/master/content-security-policy/generic/test-case.sub.js
struct CSPGeneratedFetch {
  struct Outcome {
    var isBlocked: Bool
    var violationCount: Int
  }

  static let origins: [String: String] = [
    "cross-http": "http://www1.web-platform.test:8000",
    "cross-https": "https://www1.web-platform.test:8443",
    "same-http": "http://web-platform.test:8000",
    "same-https": "https://web-platform.test:8443",
  ]

  var cspList: CSPList
  var document: WebURL

  /// The page at `sourceScheme` with `policy` delivered by a `<meta>` or a header.
  init(policy: String?, isPolicyInMeta: Bool, sourceScheme: String) {
    let origin = Self.origins[sourceScheme == "https" ? "same-https" : "same-http"] ?? ""
    document = WebURL(origin + "/content-security-policy/gen/test.html")!
    cspList = CSPRequestFixtureTests.cspList(
      policy ?? "", delivery: isPolicyInMeta ? "meta" : "header", document: document)
  }

  /// Runs the subresource's requests in order, stopping at the first blocked one; nil when the
  /// subresource kind or origin is unknown.
  func fetch(_ subresource: String, origin: String, redirection: String) -> Outcome? {
    guard let destination = Self.destination(of: subresource),
      let base = Self.origins[origin],
      let target = WebURL(base + "/common/security-features/subresource/x")
    else { return nil }

    var urls = [target]
    if subresource.hasSuffix("-import-data") {
      urls.insert(WebURL("data:text/javascript,import '\(target.serialized)';")!, at: 0)
    } else if subresource.hasSuffix("-import") {
      let importer = document.origin.serialized + "/common/security-features/subresource/x"
      urls.insert(WebURL(importer)!, at: 0)
    }
    var violations = 0
    for (index, url) in urls.enumerated() {
      let isTarget = index == urls.count - 1
      let checked = check(url, destination: destination, redirection: isTarget ? redirection : "")
      violations += checked.violationCount
      if checked.isBlocked { return Outcome(isBlocked: true, violationCount: violations) }
    }
    return Outcome(isBlocked: false, violationCount: violations)
  }

  /// One fetch of `url`, following the redirect `redirection` asks for.
  private func check(_ url: WebURL, destination: RequestDestination, redirection: String)
    -> Outcome
  {
    var request = CSPRequest(url: url, destination: destination)
    var hops = [url]
    if let redirect = Self.redirect(url, redirection) { hops.append(redirect) }
    for (count, hop) in hops.enumerated() {
      request.currentURL = hop
      request.redirectCount = count
      let result = cspList.shouldBlock(request)
      if result.isBlocked {
        return Outcome(isBlocked: true, violationCount: result.violations.count)
      }
    }
    let result = cspList.shouldBlock(responseAt: request.currentURL, to: request)
    return Outcome(isBlocked: result.isBlocked, violationCount: result.violations.count)
  }

  /// `subresource.py`'s redirect targets: the same URL, or the other origin of the two hosts.
  static func redirect(_ url: WebURL, _ redirection: String) -> WebURL? {
    var target = url
    switch redirection {
    case "keep-origin":
      return target
    case "swap-origin":
      let host = url.attributes.hostname
      let prefix = "www1."
      target.attributes.hostname =
        host.hasPrefix(prefix) ? String(host.dropFirst(prefix.count)) : prefix + host
      return target
    default:
      return nil
    }
  }

  /// The destination of every request the subresource kind makes.
  static func destination(of subresource: String) -> RequestDestination? {
    if subresource == "script-tag" { return .script }
    if subresource.hasPrefix("sharedworker-") { return .sharedworker }
    if subresource.hasPrefix("worker-") { return .worker }
    if subresource.hasPrefix("worklet-audio") { return .audioworklet }
    if subresource.hasPrefix("worklet-paint") { return .paintworklet }
    // Fetch has no destination of its own for animation and layout worklets.
    if subresource.hasPrefix("worklet-") { return .script }
    return nil
  }
}
