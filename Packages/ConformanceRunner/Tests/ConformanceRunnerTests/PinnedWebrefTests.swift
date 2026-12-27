import Foundation
import Testing

@testable import ConformanceRunner

/// The readers against the webref `script/bootstrap` pins, so a new pin whose data they cannot
/// read fails here, before a package's coverage check finds nothing.
struct PinnedWebrefTests {
  static let webref = Webref(folders: PackageFolders(containing: #filePath))

  @Test func readsTheCSSProperties() throws {
    let properties = try Self.webref.cssProperties()
    #expect(properties.contains(WebrefCSSProperty(name: "text-transform", spec: "css-text-4")))
    #expect(properties.count > 500)
  }

  @Test func readsTheElements() throws {
    let elements = try Self.webref.elements()
    let div = WebrefElement(name: "div", spec: "html", interface: "HTMLDivElement")
    #expect(elements.contains(div))
    #expect(elements.contains { $0.name == "circle" && $0.spec == "SVG2" })
    #expect(elements.contains { $0.name == "mfrac" && $0.spec == "mathml-core" })
  }

  @Test func readsTheElementAttributes() throws {
    let attributes = try Self.webref.elementAttributes(inSpec: "html")
    #expect(attributes.contains { $0.name == "href" && $0.elements.contains("a") })
    #expect(attributes.contains { $0.name == "class" && $0.elements == ["global"] })
  }

  @Test func readsTheInterfacesExposedOnWindow() throws {
    let interfaces = try Self.webref.interfaces(exposedOn: "Window")
    let node = try #require(interfaces.first { $0.name == "Node" })
    #expect(node.spec == "dom")
    #expect(node.members.contains { $0.name == "appendChild" && $0.kind == "operation" })
    let element = try #require(interfaces.first { $0.name == "Element" })
    #expect(element.members.contains { $0.name == "innerHTML" && $0.spec == "html" })
    #expect(element.members.contains { $0.name == "append" && $0.spec == "dom" })
    #expect(interfaces.contains { $0.name == "console" && $0.kind == "namespace" })
    #expect(!interfaces.contains { $0.name == "WorkerGlobalScope" })
  }
}
