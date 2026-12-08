import Foundation
import ImageIO

/// Checks on fetched bytes that claim to be an image.
enum ImageData {
  /// Whether the system's image decoders can read `data` as at least one
  /// image. An error page served for a missing icon is not one.
  static func isDecodable(_ data: Data) -> Bool {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return false }

    return CGImageSourceGetCount(source) > 0 && CGImageSourceGetType(source) != nil
  }
}
