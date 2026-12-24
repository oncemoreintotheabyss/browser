import Foundation
import UniformTypeIdentifiers

/// The symbol for an address that is directly of a file, such as an image
/// or a PDF, going by the address's filename extension.
struct FileSymbol {
  let url: URL

  /// The name of the SF Symbol, or `nil` when the address does not name one
  /// of the kinds of file with a symbol.
  var name: String? {
    let filenameExtension = url.pathExtension.lowercased()
    guard !filenameExtension.isEmpty else { return nil }

    // The system knows no type for Atom feeds.
    guard filenameExtension != "atom" else { return Self.feed }
    guard let type = UTType(filenameExtension: filenameExtension) else { return nil }

    return Self.symbolsByFamily.first { type.conforms(to: $0.family) }?.symbol
      ?? Self.symbolsByType[type]
  }

  private static let feed = "wifi.square.fill"

  /// Kinds of file with many formats, each of which conforms to its family.
  private static let symbolsByFamily: [(family: UTType, symbol: String)] = [
    (.audio, "waveform.path"),
    (.image, "photo"),
    (.movie, "play.rectangle.fill"),
    (.pdf, "richtext.page.fill"),
  ]

  /// Single formats, matched exactly: the types that conform to plain text
  /// or XML include the scripts and markup that web pages are served from,
  /// such as PHP and XHTML.
  private static let symbolsByType: [UTType: String] = [
    .commaSeparatedText: "rectangle.split.3x3",
    .json: "curlybraces.square.fill",
    .plainText: "text.document.fill",
    .rss: feed,
    .vCard: "person.crop.square.filled.and.at.rectangle.fill",
    .xml: "chevron.left.forwardslash.chevron.right",
  ]
}

extension UTType {
  fileprivate static let rss = UTType(importedAs: "public.rss")
}
