import CoreGraphics
import Foundation
import Testing

/// One pixel of a decoded image: premultiplied RGBA, 8 bits per channel.
struct RGBA: Equatable, CustomStringConvertible {
  let red: UInt8
  let green: UInt8
  let blue: UInt8
  let alpha: UInt8

  init(_ red: UInt8, _ green: UInt8, _ blue: UInt8, _ alpha: UInt8 = 255) {
    self.red = red
    self.green = green
    self.blue = blue
    self.alpha = alpha
  }

  /// The pixel at `column`, `row` (top row 0) of an image in the decoder's
  /// output format.
  init(of image: CGImage, column: Int, row: Int) throws {
    let data = try #require(image.dataProvider?.data as Data?)
    let offset = row * image.bytesPerRow + column * 4
    self.init(data[offset], data[offset + 1], data[offset + 2], data[offset + 3])
  }

  /// Whether every channel is within `tolerance` of `other`'s.
  func isClose(to other: RGBA, tolerance: Int) -> Bool {
    let pairs = [(red, other.red), (green, other.green), (blue, other.blue), (alpha, other.alpha)]
    return pairs.allSatisfy { abs(Int($0) - Int($1)) <= tolerance }
  }

  var description: String { "(\(red), \(green), \(blue), \(alpha))" }

  static let red = RGBA(255, 0, 0)
  static let green = RGBA(0, 255, 0)
  static let blue = RGBA(0, 0, 255)
  static let white = RGBA(255, 255, 255)
  static let black = RGBA(0, 0, 0)
  static let yellow = RGBA(255, 255, 0)
  static let cyan = RGBA(0, 255, 255)
  static let magenta = RGBA(255, 0, 255)
  static let transparent = RGBA(0, 0, 0, 0)
}
