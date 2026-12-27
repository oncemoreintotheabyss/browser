import Foundation
import Testing

@testable import ConformanceRunner

struct WebrefTests {
  static let webref = Webref(folder: Fixtures.folder.appending(path: "Webref"))

  @Test func readsEachCSSPropertyWithTheSpecThatDefinesIt() throws {
    #expect(
      try Self.webref.cssProperties() == [
        WebrefCSSProperty(name: "background-color", spec: "css-backgrounds-4"),
        WebrefCSSProperty(name: "text-transform", spec: "css-text"),
      ])
  }

  @Test func readsEachElementWithItsSpecAndInterface() throws {
    #expect(
      try Self.webref.elements() == [
        WebrefElement(name: "a", spec: "html", interface: "HTMLAnchorElement"),
        WebrefElement(name: "div", spec: "html", interface: "HTMLDivElement"),
        WebrefElement(name: "rect", spec: "SVG2", interface: "SVGRectElement"),
        WebrefElement(name: "svg", spec: "SVG2", interface: "SVGSVGElement"),
      ])
  }

  @Test func readsTheElementAttributesASpecDefines() throws {
    #expect(
      try Self.webref.elementAttributes(inSpec: "html") == [
        WebrefElementAttribute(name: "class", elements: ["global"], spec: "html"),
        WebrefElementAttribute(name: "href", elements: ["a", "area"], spec: "html"),
      ])
  }

  @Test func aSpecWithoutDefinitionsDefinesNoAttributes() throws {
    #expect(try Self.webref.elementAttributes(inSpec: "none") == [])
  }

  @Test func aPackageFindsWebrefInItsSuites() {
    let webref = Webref(folders: Fixtures.packageFolders())
    #expect(webref.folder == Fixtures.folder.appending(path: "LinkedSuites/webref"))
  }
}
