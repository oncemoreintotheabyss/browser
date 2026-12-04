import WebURL

/// Policy directives written as an `allow` attribute, and the container policy an `<iframe>`'s
/// attributes give its navigable (Permissions Policy 9.3, 9.4).
public enum PermissionsPolicyDirective {
  /// Parse policy directive: `value` split on `;`, each entry a feature token and its
  /// allowlist. An empty allowlist means `'src'` when there is a target origin. An origin whose
  /// host holds `*` is left out: the attribute's grammar forbids one (5.1), and
  /// `permissions-policy-header-policy-allowed-for-wildcard.https.sub.html` expects it ignored.
  ///
  /// https://w3c.github.io/webappsec-permissions-policy/#algo-parse-policy-directive
  public static func parse(
    _ value: String,
    containerOrigin: WebURL.Origin,
    targetOrigin: WebURL.Origin?,
    registry: PermissionsPolicyRegistry
  ) -> [String: PermissionsPolicyAllowlist] {
    var directive: [String: PermissionsPolicyAllowlist] = [:]
    for declaration in value.split(separator: ";", omittingEmptySubsequences: false) {
      let tokens = ASCII.splitOnWhitespace(declaration)
      guard let name = tokens.first, let feature = registry.feature(named: name),
        directive[feature.name] == nil
      else { continue }

      let targets = Array(tokens.dropFirst())
      directive[feature.name] = allowlist(
        targets, containerOrigin: containerOrigin, targetOrigin: targetOrigin)
    }
    return directive
  }

  /// Process permissions policy attributes for an `<iframe>`: its `allow` attribute, then
  /// `allowfullscreen`, which allows `fullscreen` everywhere unless `allow` named it.
  /// `declaredOrigin` is the iframe's declared origin (HTML), the origin its `src` or
  /// `srcdoc` gives.
  ///
  /// https://w3c.github.io/webappsec-permissions-policy/#algo-process-policy-attributes
  public static func containerPolicy(
    allow: String?,
    allowFullscreen: Bool,
    documentOrigin: WebURL.Origin,
    declaredOrigin: WebURL.Origin?,
    registry: PermissionsPolicyRegistry
  ) -> [String: PermissionsPolicyAllowlist] {
    var policy = parse(
      allow ?? "",
      containerOrigin: documentOrigin,
      targetOrigin: declaredOrigin,
      registry: registry
    )
    if allowFullscreen, policy["fullscreen"] == nil, registry.feature(named: "fullscreen") != nil {
      policy["fullscreen"] = .all
    }
    return policy
  }

  private static func allowlist(
    _ targets: [String],
    containerOrigin: WebURL.Origin,
    targetOrigin: WebURL.Origin?
  ) -> PermissionsPolicyAllowlist {
    if targets.contains("*") { return .all }
    var allowlist = PermissionsPolicyAllowlist()
    if targets.isEmpty { allowlist.srcOrigin = targetOrigin }
    for element in targets {
      if element.lowercased() == "'self'" {
        allowlist.selfOrigin = containerOrigin
        continue
      }
      if let targetOrigin, element.lowercased() == "'src'" {
        allowlist.srcOrigin = targetOrigin
        continue
      }
      guard let url = WebURL(element), url.scheme != "blob", url.username.isEmpty,
        url.password.isEmpty,
        case .tuple(_, let host, _) = url.origin, !host.serialized.contains("*"),
        let expression = PermissionsPolicyAllowlist.sourceExpression(url.origin.serialized)
      else { continue }

      allowlist.expressions.append(expression)
    }
    return allowlist
  }
}
