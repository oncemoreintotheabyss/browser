/// The kinds of inline behavior an inline check is about.
///
/// https://w3c.github.io/webappsec-csp/#should-block-inline
public enum CSPInlineType: String, Sendable, Hashable, CaseIterable {
  /// A `javascript:` URL navigated to.
  case navigation
  /// An inline `<script>`.
  case script
  /// An event handler attribute such as `onclick`.
  case scriptAttribute = "script attribute"
  /// An inline `<style>`.
  case style
  /// A `style` attribute.
  case styleAttribute = "style attribute"
}
