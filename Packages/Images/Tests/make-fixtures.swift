// Writes the image fixtures in Tests/Fixtures with ImageIO, which ships with
// macOS. Run it with `script/make-fixtures`; AGENT.md says what each file is.
// Not part of any target: SwiftPM ignores it, `swift` runs it as a script.

import CoreGraphics
import Foundation
import ImageIO

struct Pixel {
  let red: UInt8
  let green: UInt8
  let blue: UInt8
  let alpha: UInt8
}

let red = Pixel(red: 255, green: 0, blue: 0, alpha: 255)
let green = Pixel(red: 0, green: 255, blue: 0, alpha: 255)
let blue = Pixel(red: 0, green: 0, blue: 255, alpha: 255)
let white = Pixel(red: 255, green: 255, blue: 255, alpha: 255)
let black = Pixel(red: 0, green: 0, blue: 0, alpha: 255)
let yellow = Pixel(red: 255, green: 255, blue: 0, alpha: 255)
let cyan = Pixel(red: 0, green: 255, blue: 255, alpha: 255)
let magenta = Pixel(red: 255, green: 0, blue: 255, alpha: 255)
let transparent = Pixel(red: 0, green: 0, blue: 0, alpha: 0)

let opaqueQuad = [red, green, blue, white, black, yellow, cyan, magenta]
let translucentQuad = [red, green, blue, white, black, yellow, cyan, transparent]

func makeImage(
  width: Int,
  height: Int,
  colorSpace: CGColorSpace = CGColorSpace(name: CGColorSpace.sRGB)!,
  pixel: (Int, Int) -> Pixel
) -> CGImage {
  var bytes: [UInt8] = []
  for row in 0..<height {
    for column in 0..<width {
      let value = pixel(column, row)
      bytes += [value.red, value.green, value.blue, value.alpha]
    }
  }
  let provider = CGDataProvider(data: Data(bytes) as CFData)!
  return CGImage(
    width: width,
    height: height,
    bitsPerComponent: 8,
    bitsPerPixel: 32,
    bytesPerRow: width * 4,
    space: colorSpace,
    bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue),
    provider: provider,
    decode: nil,
    shouldInterpolate: false,
    intent: .defaultIntent
  )!
}

func quad(_ pixels: [Pixel], scale: Int = 1) -> CGImage {
  makeImage(width: 4 * scale, height: 2 * scale) { column, row in
    pixels[(row / scale) * 4 + column / scale]
  }
}

func solid(_ pixel: Pixel) -> CGImage {
  makeImage(width: 32, height: 16) { _, _ in pixel }
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])

func write(
  _ name: String,
  type: String,
  frames: [(CGImage, [CFString: Any])],
  properties: [CFString: Any] = [:]
) {
  let url = folder.appendingPathComponent(name)
  let destination = CGImageDestinationCreateWithURL(
    url as CFURL, type as CFString, frames.count, nil)!
  CGImageDestinationSetProperties(destination, properties as CFDictionary)
  for (image, frameProperties) in frames {
    CGImageDestinationAddImage(destination, image, frameProperties as CFDictionary)
  }
  guard CGImageDestinationFinalize(destination) else {
    print("could not write \(name)")
    exit(1)
  }
}

let lossless: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: 1.0]

// Lossless formats: eight colors in 4 by 2 pixels. Lossy formats: the same
// colors in 8 by 8 blocks, 32 by 16 pixels, so each block's middle is exact
// enough to test.
write("rgba-4x2.png", type: "public.png", frames: [(quad(translucentQuad), [:])])
write("rgb-4x2.gif", type: "com.compuserve.gif", frames: [(quad(opaqueQuad), [:])])
write("rgb-4x2.bmp", type: "com.microsoft.bmp", frames: [(quad(opaqueQuad), [:])])
write("rgba-4x2.tiff", type: "public.tiff", frames: [(quad(translucentQuad), [:])])
write("rgb-32x16.jpeg", type: "public.jpeg", frames: [(quad(opaqueQuad, scale: 8), lossless)])
write("rgb-32x16.jp2", type: "public.jpeg-2000", frames: [(quad(opaqueQuad, scale: 8), lossless)])
// The AVIF encoder refuses a quality of 1.
let nearlyLossless: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: 0.9]
write("rgb-32x16.avif", type: "public.avif", frames: [(quad(opaqueQuad, scale: 8), nearlyLossless)])
write("rgb-32x16.heic", type: "public.heic", frames: [(quad(opaqueQuad, scale: 8), nearlyLossless)])
// ICO entries are square: 16 by 16, the left half red, the right half transparent.
let halfRed = makeImage(width: 16, height: 16) { column, _ in column < 8 ? red : transparent }
write("rgba-16x16.ico", type: "com.microsoft.ico", frames: [(halfRed, [:])])

// Stored 32 by 16, EXIF orientation 6: shown rotated 90 degrees clockwise, 16 by 32.
write(
  "orientation-6.jpeg",
  type: "public.jpeg",
  frames: [(quad(opaqueQuad, scale: 8), lossless.merging([kCGImagePropertyOrientation: 6]) { $1 })]
)

// No EXIF resolution fixture: ImageIO rewrites PixelXDimension and
// PixelYDimension to the stored size. WPT's density-size-correction JPEGs are
// used instead.

// Three frames, red, green, blue, for 0, 0.05, and 0.2 seconds.
let delays = [0.0, 0.05, 0.2]
let colors = [red, green, blue]

write(
  "animated.gif",
  type: "com.compuserve.gif",
  frames: zip(colors, delays).map { color, delay in
    (solid(color), [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFUnclampedDelayTime: delay]])
  },
  properties: [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 2]]
)
write(
  "animated.png",
  type: "public.png",
  frames: zip(colors, delays).map { color, delay in
    (solid(color), [kCGImagePropertyPNGDictionary: [kCGImagePropertyAPNGUnclampedDelayTime: delay]])
  },
  properties: [kCGImagePropertyPNGDictionary: [kCGImagePropertyAPNGLoopCount: 0]]
)
// No HEICS: on macOS 27.2 `CGImageDestinationCreateWithData` returns nil for
// `public.heics` although it is listed as a destination type.

// A 128 by 128 gradient, progressive, for partial decoding.
let gradient = makeImage(width: 128, height: 128) { column, row in
  Pixel(red: UInt8(column * 2), green: UInt8(row * 2), blue: 128, alpha: 255)
}
write(
  "progressive.jpeg",
  type: "public.jpeg",
  frames: [(gradient, [kCGImagePropertyJFIFDictionary: [kCGImagePropertyJFIFIsProgressive: true]])]
)

// One pixel of Display P3 red, outside sRGB.
let displayP3 = CGColorSpace(name: CGColorSpace.displayP3)!
write(
  "display-p3-red.png",
  type: "public.png",
  frames: [(makeImage(width: 1, height: 1, colorSpace: displayP3) { _, _ in red }, [:])]
)
