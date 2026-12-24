import Foundation
import Images
import ScriptEngineInterface

/// `Images`' sniffing and decoding, as a page's `img` elements ask for it through
/// `ScriptEngineInterface`'s seam. Real rather than a fake, so that the bindings' tests check
/// what a page gets.
struct PageImages: ImageDecoding {
  func naturalSize(of body: [UInt8], contentType: String?) -> ImageNaturalSize? {
    guard let image = decode(body, contentType: contentType) else { return nil }
    let dimensions = image.naturalDimensions
    return ImageNaturalSize(width: dimensions.width, height: dimensions.height)
  }

  func pixels(of body: [UInt8], contentType: String?) -> ImagePixels? {
    guard let image = decode(body, contentType: contentType) else { return nil }
    return ImagePixels(
      width: image.image.width, height: image.image.height, rgba: image.unpremultipliedPixels)
  }

  private func decode(_ body: [UInt8], contentType: String?) -> DecodedImage? {
    let supplied = contentType.flatMap { MIMEType.extract(fromContentType: $0) }
    let mimeType = ImageSniffer().imageMIMEType(of: body, supplied: supplied)
    return try? ImageDecoder().decode(Data(body), mimeType: mimeType)
  }
}
