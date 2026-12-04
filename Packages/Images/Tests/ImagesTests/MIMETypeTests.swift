import Testing

@testable import Images

@Suite struct MIMETypeTests {
  @Test func parsesTypeAndSubtype() throws {
    let mimeType = try #require(MIMEType(parsing: "image/png"))
    #expect(mimeType.type == "image")
    #expect(mimeType.subtype == "png")
    #expect(mimeType.essence == "image/png")
  }

  @Test func lowercasesAndDropsParametersAndWhitespace() throws {
    let mimeType = try #require(MIMEType(parsing: " \tIMAGE/SVG+XML ; charset=utf-8\r\n"))
    #expect(mimeType.essence == "image/svg+xml")
  }

  @Test(arguments: ["", "image", "/png", "image/", "image/p ng", "imäge/png", "image/png\u{0}"])
  func rejectsWhatTheStandardRejects(_ string: String) {
    #expect(MIMEType(parsing: string) == nil)
  }

  @Test func knowsImageAndXMLTypes() throws {
    let svg = try #require(MIMEType(parsing: "image/svg+xml"))
    #expect(svg.isImage)
    #expect(svg.isXML)
    let xml = try #require(MIMEType(parsing: "text/xml"))
    #expect(!xml.isImage)
    #expect(xml.isXML)
  }
}
