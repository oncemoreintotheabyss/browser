import WebURL

/// Content Security Policy: Embedded Enforcement, which lets an embedder require a policy of
/// the document in an `<iframe>` through its `csp` attribute. The document layer calls it when
/// it navigates a child navigable: `requiredCSP` for the `Sec-Required-CSP` request header and
/// the navigation params, `isBlocked` on the response, and `policyToEnforce` when it creates the
/// policy container.
///
/// https://w3c.github.io/webappsec-cspee/
public enum CSPEmbeddedEnforcement {
  /// The longest `csp` attribute value that is sent.
  public static let maximumAttributeLength = 4096

  /// Determine the required CSP (section 2.3.1) for a child navigable: its container's `csp`
  /// attribute when that is a valid attribute value, or else the container document's required
  /// CSP. A top-level navigable has none: the caller passes nil for both.
  public static func requiredCSP(
    attribute: String?, containerRequiredCSP: String?, containerOrigin: WebURL.Origin
  ) -> String? {
    if let attribute,
      isValidAttributeValue(
        attribute, containerRequiredCSP: containerRequiredCSP, containerOrigin: containerOrigin)
    {
      return attribute
    }
    return containerRequiredCSP
  }

  /// Is `value` a valid `csp` attribute value (section 2.1)? Not empty, at most 4,096 long, a
  /// serialized policy that is also a header value, at least as strict as the container
  /// document's required CSP (subsumed by it, both for the document's origin), and without
  /// `report-uri` or `report-to`.
  public static func isValidAttributeValue(
    _ value: String, containerRequiredCSP: String?, containerOrigin: WebURL.Origin
  ) -> Bool {
    guard !value.isEmpty, value.utf8.count <= maximumAttributeLength,
      CSPSerializedPolicyGrammar.isSerializedPolicy(value)
    else { return false }

    let policy = ContentSecurityPolicy(parsing: value, source: .header, disposition: .enforce)
    if policy.contains("report-uri") || policy.contains("report-to") { return false }
    guard let containerRequiredCSP else { return true }

    let required = ContentSecurityPolicy(
      parsing: containerRequiredCSP, source: .header, disposition: .enforce)
    return CSPSubsumption.subsumes(
      required, origin: containerOrigin, list: [policy], listOrigin: containerOrigin)
  }

  /// Is the response to a navigation request blocked by the required CSP (section 5.1)? Not
  /// when there is none, when the response allows blanket enforcement, or when its own
  /// policies subsume the required one.
  ///
  /// - Parameters:
  ///   - responsePolicies: the response's policies, parsed from its `Content-Security-Policy`
  ///     and `Content-Security-Policy-Report-Only` headers.
  ///   - allowCSPFrom: the response's `Allow-CSP-From` value, or nil.
  ///   - requestOrigin: the navigation request's origin.
  public static func isBlocked(
    responseURL: WebURL,
    responsePolicies: [ContentSecurityPolicy],
    allowCSPFrom: String?,
    requestOrigin: WebURL.Origin,
    requiredCSP: String?
  ) -> Bool {
    guard let requiredCSP else { return false }
    if allowsBlanketEnforcement(
      responseURL: responseURL, allowCSPFrom: allowCSPFrom, requestOrigin: requestOrigin)
    {
      return false
    }
    let required = ContentSecurityPolicy(
      parsing: requiredCSP, source: .header, disposition: .enforce)
    return !CSPSubsumption.subsumes(
      required, origin: responseURL.origin, list: responsePolicies,
      listOrigin: responseURL.origin)
  }

  /// Does the response allow blanket enforcement of the embedder's policy (section 5.2)? A
  /// local-scheme response does, and one whose `Allow-CSP-From` is `*` or the request's origin.
  public static func allowsBlanketEnforcement(
    responseURL: WebURL, allowCSPFrom: String?, requestOrigin: WebURL.Origin
  ) -> Bool {
    if LocalScheme.isLocal(responseURL) { return true }
    guard let allowCSPFrom else { return false }

    return allowCSPFrom == "*" || allowCSPFrom == requestOrigin.serialized
  }

  /// The required policy to add to the new document's CSP list, when the response's own
  /// policies do not already subsume it (HTML integration step 10): nil otherwise.
  public static func policyToEnforce(
    requiredCSP: String?, responseURL: WebURL, responsePolicies: [ContentSecurityPolicy]
  ) -> ContentSecurityPolicy? {
    guard let requiredCSP else { return nil }

    let required = ContentSecurityPolicy(
      parsing: requiredCSP, source: .header, disposition: .enforce)
    let subsumed = CSPSubsumption.subsumes(
      required, origin: responseURL.origin, list: responsePolicies,
      listOrigin: responseURL.origin)
    return subsumed ? nil : required
  }
}
