import Testing

@testable import Infra

/// Infra's namespaces, each the URL the spec gives it.
struct NamespacesTests {
  @Test func htmlNamespace() {
    #expect(String.htmlNamespace == "http://www.w3.org/1999/xhtml")
  }

  @Test func mathMLNamespace() {
    #expect(String.mathMLNamespace == "http://www.w3.org/1998/Math/MathML")
  }

  @Test func svgNamespace() {
    #expect(String.svgNamespace == "http://www.w3.org/2000/svg")
  }

  @Test func xlinkNamespace() {
    #expect(String.xlinkNamespace == "http://www.w3.org/1999/xlink")
  }

  @Test func xmlNamespace() {
    #expect(String.xmlNamespace == "http://www.w3.org/XML/1998/namespace")
  }

  @Test func xmlnsNamespace() {
    #expect(String.xmlnsNamespace == "http://www.w3.org/2000/xmlns/")
  }
}
