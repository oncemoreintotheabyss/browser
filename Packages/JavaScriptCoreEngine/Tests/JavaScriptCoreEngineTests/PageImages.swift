import Foundation
import Images
import ScriptEngineInterface

/// `Images`' sniffing and decoding, as a page's `img` elements ask for it through
/// `ScriptEngineInterface`'s seam. Real rather than a fake, so that the bindings' tests check
/// what a page gets.
struct PageImages: ImageDecoding {
  func naturalSize(of body: [UInt8], contentType: String?) -> ImageNaturalSize? {
    let supplied = contentType.flatMap { MIMEType.extract(fromContentType: $0) }
    let mimeType = ImageSniffer().imageMIMEType(of: body, supplied: supplied)
    guard let image = try? ImageDecoder().decode(Data(body), mimeType: mimeType) else {
      return nil
    }
    let dimensions = image.naturalDimensions
    return ImageNaturalSize(width: dimensions.width, height: dimensions.height)
  }
}
