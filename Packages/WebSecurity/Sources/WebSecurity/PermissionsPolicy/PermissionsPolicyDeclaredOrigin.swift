import Infra
import WebURL

/// An `<iframe>`'s declared origin (Permissions Policy 7.2): the origin of the document the
/// embedding page means to load in it, before it loads.
///
/// https://w3c.github.io/webappsec-permissions-policy/#declared-origin
public enum PermissionsPolicyDeclaredOrigin {
  /// Opaque when the node document is sandboxed with the sandboxed origin browsing context flag
  /// or the `sandbox` attribute lacks `allow-same-origin`; the node document's origin when
  /// `srcdoc` is set; else the origin of `src`, which the caller parses relative to the node
  /// document (nil when it is unset or fails to parse), and the node document's origin when
  /// there is none.
  public static func of(
    documentOrigin: WebURL.Origin,
    isDocumentOriginSandboxed: Bool = false,
    sandbox: String? = nil,
    hasSrcdoc: Bool = false,
    src: WebURL? = nil
  ) -> WebURL.Origin {
    if isDocumentOriginSandboxed { return .opaque }
    if let sandbox {
      let keywords = sandbox.splitOnASCIIWhitespace().map { $0.asciiLowercased() }
      if !keywords.contains("allow-same-origin") { return .opaque }
    }
    if hasSrcdoc { return documentOrigin }
    return src?.origin ?? documentOrigin
  }
}
