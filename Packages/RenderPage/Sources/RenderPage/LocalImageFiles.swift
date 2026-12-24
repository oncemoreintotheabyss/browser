import CoreGraphics
import DisplayList
import Foundation
import Images
import StyleOutput
import WebURL

/// The image files a page names, each read and decoded once, with `Images`,
/// and numbered from 1 in the order they are first asked for.
struct LocalImageFiles {
  /// The files that may be read; any other is treated as missing.
  let readableFiles: ReadableFiles

  /// The decoded images, by the number each one's content names.
  private(set) var images: [ImageIdentifier: CGImage] = [:]

  /// What each URL asked for so far shows, by its serialization: nil for
  /// one that is not a file or not an image.
  private var contents: [String: ReplacedContent?] = [:]

  /// What the file at `url` shows, or nil when `url` is not a `file` URL or
  /// names nothing that decodes as an image.
  mutating func content(at url: WebURL) -> ReplacedContent? {
    let address = url.attributes.href
    if let known = contents[address] {
      return known
    }
    var content: ReplacedContent?
    if let decoded = decode(url) {
      let identifier = UInt64(images.count + 1)
      images[ImageIdentifier(rawValue: identifier)] = decoded.image
      content = Self.content(of: decoded, identifier: identifier)
    }
    contents[address] = content
    return content
  }

  private func decode(_ url: WebURL) -> DecodedImage? {
    guard url.scheme == "file", let fileURL = URL(string: url.attributes.href),
      let data = readableFiles.data(at: fileURL)
    else { return nil }
    return try? ImageDecoder().decode(data)
  }

  /// What the tree records of a decoded image: its natural size (EXIF
  /// density and orientation applied) and its size in pixels.
  static func content(of decoded: DecodedImage, identifier: UInt64) -> ReplacedContent {
    ReplacedContent(
      image: identifier,
      naturalWidth: Double(decoded.naturalDimensions.width),
      naturalHeight: Double(decoded.naturalDimensions.height),
      pixelWidth: Double(decoded.image.width),
      pixelHeight: Double(decoded.image.height)
    )
  }
}
