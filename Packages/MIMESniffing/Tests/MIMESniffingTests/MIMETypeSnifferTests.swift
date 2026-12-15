import Foundation
import Testing

@testable import MIMESniffing

@Suite struct MIMETypeSnifferTests {
  let sniffer = MIMETypeSniffer()

  static func fixture(_ name: String) throws -> Data {
    try Data(contentsOf: WPTConformance.fixtures.appending(path: "Sniffing/\(name)"))
  }

  @Test(arguments: [
    ("binary.bin", "application/octet-stream"),
    ("flac-signature.flac", "audio/flac"),
    ("gzip.gz", "application/x-gzip"),
    ("html-bold.html", "text/html"),
    ("html-comment.html", "text/html"),
    ("html-comment-without-terminator.html", "text/html"),
    ("html-doctype-after-whitespace.html", "text/html"),
    ("html-paragraph-uppercase.html", "text/html"),
    ("mp3-without-id3.mp3", "audio/mpeg"),
    ("mp4-compatible-brand.mp4", "video/mp4"),
    ("not-a-known-tag.txt", "text/plain"),
    ("ogg-signature.ogg", "application/ogg"),
    ("pdf-signature.pdf", "application/pdf"),
    ("plain.txt", "text/plain"),
    ("png-signature.png", "image/png"),
    ("postscript.ps", "application/postscript"),
    ("rar-signature.rar", "application/x-rar-compressed"),
    ("tag-without-terminator.txt", "text/plain"),
    ("utf-16le-bom.txt", "text/plain"),
    ("utf-8-bom.txt", "text/plain"),
    ("wave-signature.wav", "audio/wave"),
    ("webm-signature.webm", "video/webm"),
    ("xml-declaration.xml", "text/xml"),
    ("zip-signature.zip", "application/zip"),
  ])
  func unknownTypes(_ name: String, _ essence: String) throws {
    let bytes = try Self.fixture(name)
    #expect(sniffer.unknownMIMEType(of: bytes, sniffsScriptable: true).essence == essence)
  }

  @Test(arguments: ["html-bold.html", "xml-declaration.xml", "pdf-signature.pdf"])
  func scriptableTypesNeedTheFlag(_ name: String) throws {
    let bytes = try Self.fixture(name)
    #expect(sniffer.unknownMIMEType(of: bytes).essence == "text/plain")
    let metadata = ResourceMetadata(contentType: nil, isNoSniff: true)
    #expect(sniffer.computedMIMEType(of: bytes, metadata: metadata).essence == "text/plain")
  }

  @Test(arguments: [nil, "unknown/unknown", "application/unknown", "*/*", "nonsense"])
  func undefinedSuppliedTypesAreSniffed(_ contentType: String?) throws {
    let bytes = try Self.fixture("html-bold.html")
    let metadata = ResourceMetadata(contentType: contentType)
    #expect(sniffer.computedMIMEType(of: bytes, metadata: metadata).essence == "text/html")
  }

  @Test func htmlAndXMLSuppliedTypesStand() throws {
    let bytes = try Self.fixture("png-signature.png")
    for contentType in ["text/html;charset=utf-8", "image/svg+xml"] {
      let metadata = ResourceMetadata(contentType: contentType)
      #expect(sniffer.computedMIMEType(of: bytes, metadata: metadata) == metadata.suppliedMIMEType)
    }
  }

  @Test func noSniffKeepsTheSuppliedType() throws {
    let bytes = try Self.fixture("png-signature.png")
    let metadata = ResourceMetadata(contentType: "image/gif", isNoSniff: true)
    #expect(sniffer.computedMIMEType(of: bytes, metadata: metadata).essence == "image/gif")
  }

  @Test func supportedImageTypesAreSniffed() throws {
    let bytes = try Self.fixture("png-signature.png")
    let gif = ResourceMetadata(contentType: "image/gif")
    #expect(sniffer.computedMIMEType(of: bytes, metadata: gif).essence == "image/png")
    let unsupported = ResourceMetadata(contentType: "image/jp2")
    #expect(sniffer.computedMIMEType(of: bytes, metadata: unsupported).essence == "image/jp2")
  }

  @Test func apacheBugValuesAreTextOrBinary() throws {
    let html = try Self.fixture("html-bold.html")
    let binary = try Self.fixture("binary.bin")
    let apache = ResourceMetadata(contentType: "text/plain; charset=UTF-8")
    #expect(apache.checksForApacheBug)
    #expect(sniffer.computedMIMEType(of: html, metadata: apache).essence == "text/plain")
    #expect(
      sniffer.computedMIMEType(of: binary, metadata: apache).essence == "application/octet-stream")
    #expect(!ResourceMetadata(contentType: "text/plain;charset=UTF-8").checksForApacheBug)
    #expect(!ResourceMetadata(contentType: "text/plain; charset=utf-8").checksForApacheBug)
  }

  @Test func onlyTheResourceHeaderIsRead() {
    let bytes =
      [UInt8](repeating: 0x20, count: MIMETypeSniffer.resourceHeaderLength) + Array("<html>".utf8)
    #expect(sniffer.unknownMIMEType(of: bytes, sniffsScriptable: true).essence == "text/plain")
  }

  @Test func fontsAreSniffedInAFontContext() throws {
    let bytes = try Self.fixture("woff2-signature.woff2")
    let supplied = MIMEType(parsing: "application/octet-stream")
    #expect(sniffer.fontMIMEType(of: bytes, supplied: supplied)?.essence == "font/woff2")
    let xml = MIMEType(parsing: "image/svg+xml")
    #expect(sniffer.fontMIMEType(of: bytes, supplied: xml) == xml)
  }

  @Test func audioAndVideoAreSniffedInAMediaContext() throws {
    let bytes = try Self.fixture("ogg-signature.ogg")
    #expect(sniffer.audioOrVideoMIMEType(of: bytes, supplied: nil)?.essence == "application/ogg")
  }
}
