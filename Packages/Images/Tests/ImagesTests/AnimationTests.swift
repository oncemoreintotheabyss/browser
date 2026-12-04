import Foundation
import Testing

@testable import Images

@Suite struct AnimationTests {
  /// The fixtures' frames are 0, 0.05, and 0.2 seconds; 0 becomes 100 ms.
  static let fixtureDurations: [Duration] = [
    .milliseconds(100), .milliseconds(50), .milliseconds(200),
  ]

  @Test func gifTimeline() throws {
    let decoder = try #require(try AnimationDecoder(Fixtures.data("animated.gif")))
    #expect(decoder.timeline.frameDurations == Self.fixtureDurations)
    // NETSCAPE loop count 2: two repeats after the first play.
    #expect(decoder.timeline.repetition == .times(3))
  }

  @Test func apngTimeline() throws {
    let decoder = try #require(try AnimationDecoder(Fixtures.data("animated.png")))
    #expect(decoder.timeline.frameDurations == Self.fixtureDurations)
    #expect(decoder.timeline.repetition == .forever)
  }

  /// WPT `images/webp-animated.webp`: frames of 1, 0.5, and 1 seconds, looping forever.
  @Test func webPTimeline() throws {
    let decoder = try #require(try AnimationDecoder(Fixtures.wptData("images/webp-animated.webp")))
    let durations: [Duration] = [.seconds(1), .milliseconds(500), .seconds(1)]
    #expect(decoder.timeline.frameDurations == durations)
    #expect(decoder.timeline.repetition == .forever)
  }

  /// WPT `images/animated-avif.avif`: 1801 frames of 40 ms, 2 by 2 pixels.
  @Test func avifSequenceTimeline() throws {
    let decoder = try #require(try AnimationDecoder(Fixtures.wptData("images/animated-avif.avif")))
    #expect(decoder.frameCount == 1801)
    #expect(decoder.timeline.frameDurations.allSatisfy { $0 == .milliseconds(40) })
    #expect(decoder.timeline.repetition == .forever)
    let frame = try decoder.frame(at: 1800)
    #expect(frame.naturalDimensions == ImageDimensions(width: 2, height: 2))
  }

  @Test(arguments: ["animated.gif", "animated.png"])
  func framesInOrder(_ name: String) throws {
    let decoder = try #require(try AnimationDecoder(Fixtures.data(name)))
    let colors: [RGBA] = [.red, .green, .blue]
    for (index, expected) in colors.enumerated() {
      let frame = try decoder.frame(at: index)
      #expect(frame.naturalDimensions == ImageDimensions(width: 32, height: 16))
      #expect(try RGBA(of: frame.image, column: 16, row: 8) == expected, "\(name) frame \(index)")
    }
    #expect(throws: ImageDecodingError.undecodable) { try decoder.frame(at: 3) }
  }

  @Test(arguments: ["rgba-4x2.png", "rgba-16x16.ico", "rgb-32x16.jpeg"])
  func stillImagesAreNotAnimations(_ name: String) throws {
    #expect(try AnimationDecoder(Fixtures.data(name)) == nil)
  }

  @Test func undecodableDataThrows() throws {
    #expect(throws: ImageDecodingError.undecodable) {
      try AnimationDecoder(Fixtures.data("not-an-image.txt"))
    }
  }
}
