import Foundation
import Testing

@testable import BrowserUI

struct FileSymbolTests {
  @Test(
    "a file is shown by its kind",
    arguments: [
      ("csv", "rectangle.split.3x3"),
      ("json", "curlybraces.square.fill"),
      ("pdf", "richtext.page.fill"),
      ("txt", "text.document.fill"),
      ("vcf", "person.crop.square.filled.and.at.rectangle.fill"),
      ("xml", "chevron.left.forwardslash.chevron.right"),
    ])
  func singleFormats(filenameExtension: String, name: String) throws {
    #expect(try symbol(for: "https://example.com/file.\(filenameExtension)") == name)
  }

  @Test("every audio format is a waveform", arguments: ["aac", "flac", "m4a", "mp3", "ogg", "wav"])
  func audio(filenameExtension: String) throws {
    #expect(try symbol(for: "https://example.com/file.\(filenameExtension)") == "waveform.path")
  }

  @Test("every image format is a photo", arguments: ["avif", "gif", "jpg", "png", "svg", "webp"])
  func image(filenameExtension: String) throws {
    #expect(try symbol(for: "https://example.com/file.\(filenameExtension)") == "photo")
  }

  @Test("every video format is a player", arguments: ["m4v", "mov", "mp4", "webm"])
  func video(filenameExtension: String) throws {
    #expect(
      try symbol(for: "https://example.com/file.\(filenameExtension)") == "play.rectangle.fill")
  }

  @Test("a feed has a symbol of its own", arguments: ["atom", "rss"])
  func feed(filenameExtension: String) throws {
    #expect(try symbol(for: "https://example.com/blog.\(filenameExtension)") == "wifi.square.fill")
  }

  @Test(
    "the extension counts in any case, and with a query and a fragment after it",
    arguments: ["https://example.com/a.JPG", "https://example.com/a.jpg?width=100#top"])
  func addressForms(address: String) throws {
    #expect(try symbol(for: address) == "photo")
  }

  @Test(
    "a web page, or an extension with no symbol, is not a file",
    arguments: [
      "https://example.com",
      "https://example.com/page",
      "https://example.com/index.html",
      "https://example.com/index.php",
      "https://example.com/index.xhtml",
      "https://example.com/script.js",
      "https://example.com/jane.doe",
      "https://example.com/search?file=a.jpg",
    ])
  func notAFile(address: String) throws {
    #expect(try symbol(for: address) == nil)
  }

  private func symbol(for address: String) throws -> String? {
    try FileSymbol(url: #require(URL(string: address))).name
  }
}
