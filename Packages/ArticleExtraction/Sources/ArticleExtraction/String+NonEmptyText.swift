import Infra

extension String {
  /// This text with its whitespace collapsed, or nil when that leaves nothing.
  var nonEmptyText: String? {
    let text = strippingAndCollapsingASCIIWhitespace()
    return text.isEmpty ? nil : text
  }
}
