/// Which directive governs a request or an inline check, and which directives fall back to
/// which (section 6.8).
///
/// https://w3c.github.io/webappsec-csp/#directive-algorithms
public enum CSPEffectiveDirective {
  /// The effective directive for a request, or nil for a report (section 6.8.1).
  ///
  /// https://w3c.github.io/webappsec-csp/#effective-directive-for-a-request
  public static func forRequest(
    destination: RequestDestination,
    initiator: RequestInitiator
  ) -> String? {
    if initiator == .prefetch || initiator == .prerender { return "default-src" }
    switch destination {
    case .manifest: return "manifest-src"
    case .embed, .object: return "object-src"
    case .frame, .iframe: return "frame-src"
    case .audio, .track, .video: return "media-src"
    case .font: return "font-src"
    case .image: return "img-src"
    case .style: return "style-src-elem"
    case .audioworklet, .paintworklet, .script, .xslt: return "script-src-elem"
    case .serviceworker, .sharedworker, .worker: return "worker-src"
    case .report: return nil
    case .document, .json, .none, .text, .webidentity: return "connect-src"
    }
  }

  /// The effective directive for an inline check of `type` (section 6.8.2).
  ///
  /// https://w3c.github.io/webappsec-csp/#effective-directive-for-inline-check
  public static func forInline(_ type: CSPInlineType) -> String {
    switch type {
    case .navigation, .script: "script-src-elem"
    case .scriptAttribute: "script-src-attr"
    case .style: "style-src-elem"
    case .styleAttribute: "style-src-attr"
    }
  }

  /// The directives a fetch directive falls back to, most relevant first, itself included
  /// (section 6.8.3).
  ///
  /// https://w3c.github.io/webappsec-csp/#directive-fallback-list
  public static func fallbackList(_ name: String) -> [String] {
    switch name {
    case "script-src-elem": ["script-src-elem", "script-src", "default-src"]
    case "script-src-attr": ["script-src-attr", "script-src", "default-src"]
    case "style-src-elem": ["style-src-elem", "style-src", "default-src"]
    case "style-src-attr": ["style-src-attr", "style-src", "default-src"]
    case "worker-src": ["worker-src", "child-src", "script-src", "default-src"]
    case "connect-src": ["connect-src", "default-src"]
    case "manifest-src": ["manifest-src", "default-src"]
    case "object-src": ["object-src", "default-src"]
    case "frame-src": ["frame-src", "child-src", "default-src"]
    case "media-src": ["media-src", "default-src"]
    case "font-src": ["font-src", "default-src"]
    case "img-src": ["img-src", "default-src"]
    default: []
    }
  }

  /// Should the directive named `directiveName` run for `effectiveName` in `policy`: is it the
  /// first in the fallback list that the policy has (section 6.8.4)?
  ///
  /// https://w3c.github.io/webappsec-csp/#should-directive-execute
  public static func shouldExecute(
    _ effectiveName: String?,
    _ directiveName: String,
    in policy: ContentSecurityPolicy
  ) -> Bool {
    guard let effectiveName else { return false }

    for fallback in fallbackList(effectiveName) {
      if directiveName == fallback { return true }
      if policy.contains(fallback) { return false }
    }
    return false
  }
}
