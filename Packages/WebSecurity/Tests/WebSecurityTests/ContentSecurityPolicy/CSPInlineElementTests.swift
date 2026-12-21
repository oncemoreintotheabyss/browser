import Testing

@testable import WebSecurity

@Suite struct CSPInlineElementTests {
  /// "Is element nonceable?" looks for `<script` and `<style` by ASCII case-insensitive match,
  /// so the Kelvin sign, which Unicode lowercases to `k`, does not make `<lin\u{212A}` a `<link`.
  @Test func markupIsMatchedByASCIICaseOnly() {
    let element = CSPInlineElement(
      isScript: true,
      attributes: [
        CSPInlineElement.Attribute(name: "nonce", value: ""),
        CSPInlineElement.Attribute(name: "data", value: "<lin\u{212A}"),
      ],
      nonce: "secret")

    #expect(element.isNonceable)
  }

  @Test func markupInAnyASCIICaseIsSuspicious() {
    let element = CSPInlineElement(
      isScript: true,
      attributes: [
        CSPInlineElement.Attribute(name: "nonce", value: ""),
        CSPInlineElement.Attribute(name: "data", value: "<LINK"),
      ],
      nonce: "secret")

    #expect(!element.isNonceable)
  }
}
