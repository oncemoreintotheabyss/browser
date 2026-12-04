import Raster

/// How far apart two bitmaps of the same size are.
struct BitmapComparison {
  /// How many pixels have a channel that differs by more than the
  /// tolerance.
  let differingPixels: Int

  /// The largest difference found in any channel of any pixel.
  let largestChannelDifference: Int

  /// A picture of where the bitmaps differ: white where they are the same,
  /// yellow where they differ within the tolerance, red where they differ
  /// by more.
  let difference: Bitmap

  /// Compares two bitmaps pixel by pixel.
  ///
  /// - Precondition: the bitmaps have the same width and height.
  init(_ actual: Bitmap, _ expected: Bitmap, channelTolerance: Int) {
    precondition(actual.width == expected.width && actual.height == expected.height, "sizes differ")
    var differingPixels = 0
    var largest = 0
    var picture: [UInt8] = []
    picture.reserveCapacity(actual.bytes.count)

    for offset in stride(from: 0, to: actual.bytes.count, by: Bitmap.bytesPerPixel) {
      // Written out, not mapped: this runs for every pixel of every
      // reference image, in an unoptimized test build.
      var distance = 0
      for channel in offset..<(offset + Bitmap.bytesPerPixel) {
        distance = max(distance, abs(Int(actual.bytes[channel]) - Int(expected.bytes[channel])))
      }
      largest = max(largest, distance)
      if distance > channelTolerance {
        differingPixels += 1
        picture += [255, 0, 0, 255]
      } else if distance > 0 {
        picture += [255, 255, 0, 255]
      } else {
        picture += [255, 255, 255, 255]
      }
    }

    self.differingPixels = differingPixels
    self.largestChannelDifference = largest
    self.difference = Bitmap(
      width: actual.width,
      height: actual.height,
      scale: actual.scale,
      bytes: picture
    )
  }
}
