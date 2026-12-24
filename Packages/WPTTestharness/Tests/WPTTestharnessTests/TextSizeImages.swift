import Foundation
import ScriptEngineInterface

/// Images whose body is their size written as text, `3x5`, and anything else undecodable:
/// enough to show that the page's image decoder reaches its realm. Their pixels are all
/// transparent black.
struct TextSizeImages: ImageDecoding {
  func naturalSize(of body: [UInt8], contentType: String?) -> ImageNaturalSize? {
    let text = String(decoding: body, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    let sides = text.split(separator: "x").compactMap { Int($0) }
    guard sides.count == 2 else { return nil }
    return ImageNaturalSize(width: sides[0], height: sides[1])
  }

  func pixels(of body: [UInt8], contentType: String?) -> ImagePixels? {
    guard let size = naturalSize(of: body, contentType: contentType) else { return nil }
    let rgba = [UInt8](repeating: 0, count: size.width * size.height * 4)
    return ImagePixels(width: size.width, height: size.height, rgba: rgba)
  }
}
