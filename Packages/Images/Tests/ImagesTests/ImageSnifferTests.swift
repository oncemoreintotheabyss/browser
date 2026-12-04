import Foundation
import Testing

@testable import Images

@Suite struct ImageSnifferTests {
  let sniffer = ImageSniffer()

  @Test(arguments: [
    ("animated.gif", "image/gif"),
    ("animated.png", "image/png"),
    ("rgb-32x16.avif", "image/avif"),
    ("rgb-32x16.heic", "image/heic"),
    ("rgb-32x16.jpeg", "image/jpeg"),
    ("rgb-4x2.bmp", "image/bmp"),
    ("rgb-4x2.gif", "image/gif"),
    ("rgba-16x16.ico", "image/x-icon"),
    ("rgba-4x2.png", "image/png"),
  ])
  func signatures(_ name: String, _ essence: String) throws {
    let bytes = try Fixtures.data(name)
    #expect(sniffer.matchImageTypePattern(bytes)?.essence == essence)
  }

  @Test(arguments: [
    ("images/webp-animated.webp", "image/webp"),
    ("images/animated-avif.avif", "image/avif"),
  ])
  func signaturesInWPTImages(_ path: String, _ essence: String) throws {
    let bytes = try Fixtures.wptData(path)
    #expect(sniffer.matchImageTypePattern(bytes)?.essence == essence)
  }

  @Test(arguments: ["green-4x2.svg", "not-an-image.txt", "rgb-32x16.jp2", "rgba-4x2.tiff"])
  func noSignature(_ name: String) throws {
    #expect(sniffer.matchImageTypePattern(try Fixtures.data(name)) == nil)
  }

  @Test func tooShortForAnySignature() {
    #expect(sniffer.matchImageTypePattern([0xFF, 0xD8]) == nil)
    #expect(sniffer.matchImageTypePattern([]) == nil)
  }

  /// WPT `mimesniff/sniffing/resources/png-image.png` is served as
  /// `text/plain`. Navigating to it must not show an image
  /// (`mislabeled-binary-resource.tentative.window.js`), but in an image
  /// context the signature wins over the supplied type.
  @Test func signatureBeatsSuppliedType() throws {
    let bytes = try Fixtures.wptData("mimesniff/sniffing/resources/png-image.png")
    let computed = sniffer.computedMIMEType(of: bytes, supplied: MIMEType(parsing: "text/plain"))
    #expect(computed?.essence == "image/png")
  }

  @Test func xmlTypeIsTrustedAsSupplied() throws {
    let bytes = try Fixtures.data("rgba-4x2.png")
    let computed = sniffer.computedMIMEType(of: bytes, supplied: MIMEType(parsing: "image/svg+xml"))
    #expect(computed?.essence == "image/svg+xml")
  }

  @Test func withoutSignatureTheSuppliedTypeStands() throws {
    let bytes = try Fixtures.data("rgb-32x16.jp2")
    let supplied = MIMEType(parsing: "image/jp2")
    #expect(sniffer.computedMIMEType(of: bytes, supplied: supplied) == supplied)
    #expect(sniffer.imageMIMEType(of: bytes, supplied: supplied) == supplied)
  }

  @Test func notAnImage() throws {
    let bytes = try Fixtures.data("not-an-image.txt")
    #expect(sniffer.imageMIMEType(of: bytes, supplied: nil) == nil)
    #expect(sniffer.imageMIMEType(of: bytes, supplied: MIMEType(parsing: "text/html")) == nil)
    #expect(
      sniffer.computedMIMEType(of: bytes, supplied: MIMEType(parsing: "text/html"))?.essence
        == "text/html")
  }

  @Test func onlyTheResourceHeaderIsRead() {
    let bytes =
      [UInt8](repeating: 0x20, count: ImageSniffer.resourceHeaderLength) + Array("GIF89a".utf8)
    #expect(sniffer.matchImageTypePattern(bytes) == nil)
  }
}
