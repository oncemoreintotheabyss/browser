import Testing

@testable import Infra

/// Infra's namespaces, each the URL the spec gives it.
struct NamespaceTests {
  @Test func htmlNamespace() {
    #expect(Namespace.html == "http://www.w3.org/1999/xhtml")
  }

  @Test func mathMLNamespace() {
    #expect(Namespace.mathML == "http://www.w3.org/1998/Math/MathML")
  }

  @Test func svgNamespace() {
    #expect(Namespace.svg == "http://www.w3.org/2000/svg")
  }

  @Test func xlinkNamespace() {
    #expect(Namespace.xlink == "http://www.w3.org/1999/xlink")
  }

  @Test func xmlNamespace() {
    #expect(Namespace.xml == "http://www.w3.org/XML/1998/namespace")
  }

  @Test func xmlnsNamespace() {
    #expect(Namespace.xmlns == "http://www.w3.org/2000/xmlns/")
  }
}
