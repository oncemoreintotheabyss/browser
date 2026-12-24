import WebURL

@testable import WebSecurity

/// An `<iframe>` of the embedded-enforcement tests navigated as HTML does with CSP Embedded
/// Enforcement: its required CSP (the `Sec-Required-CSP` header the server echoes), whether
/// the response is blocked, and the CSP list of the document it makes.
struct EmbeddedEnforcementFrame {
  var requiredCSP: String?
  var isBlocked: Bool
  var cspList: CSPList

  /// - Parameters:
  ///   - attribute: the `<iframe>`'s `csp` attribute.
  ///   - container: the required CSP and origin of the document the `<iframe>` is in.
  ///   - responseURL: where the response comes from.
  ///   - policies: its `Content-Security-Policy` field values.
  ///   - allowCSPFrom: its `Allow-CSP-From` value.
  init(
    attribute: String?,
    container: (requiredCSP: String?, origin: WebURL.Origin) = (nil, Self.top.origin),
    responseURL: WebURL,
    policies: [String] = [],
    reportOnlyPolicies: [String] = [],
    allowCSPFrom: String? = nil
  ) {
    requiredCSP = CSPEmbeddedEnforcement.requiredCSP(
      attribute: attribute, containerRequiredCSP: container.requiredCSP,
      containerOrigin: container.origin)
    let responsePolicies =
      ContentSecurityPolicy.policies(parsingHeaderValues: policies, disposition: .enforce)
      + ContentSecurityPolicy.policies(
        parsingHeaderValues: reportOnlyPolicies, disposition: .report)
    isBlocked = CSPEmbeddedEnforcement.isBlocked(
      responseURL: responseURL, responsePolicies: responsePolicies,
      allowCSPFrom: allowCSPFrom, requestOrigin: container.origin, requiredCSP: requiredCSP)
    let required = CSPEmbeddedEnforcement.policyToEnforce(
      requiredCSP: requiredCSP, responseURL: responseURL, responsePolicies: responsePolicies)
    cspList = CSPList(
      policies: responsePolicies + (required.map { [$0] } ?? []), selfOrigin: responseURL.origin)
  }

  static let top = EmbeddedEnforcementPage.sameOrigin

  /// Whether the document runs an inline `<script>` with `nonce`, or with none.
  func runsInlineScript(nonce: String?) -> Bool {
    let attributes = nonce.map { [CSPInlineElement.Attribute(name: "nonce", value: $0)] } ?? []
    let element = CSPInlineElement(
      isScript: true, attributes: attributes, nonce: nonce ?? "", isParserInserted: true)
    return !cspList.shouldBlockInline(element, type: .script, source: "").isBlocked
  }

  /// Whether the document loads an image from `url`.
  func loadsImage(_ url: WebURL) -> Bool {
    !cspList.shouldBlock(CSPRequest(url: url, destination: .image)).isBlocked
  }
}
