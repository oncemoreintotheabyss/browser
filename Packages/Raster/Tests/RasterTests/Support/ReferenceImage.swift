import DisplayList
import Foundation
import Raster
import Testing

/// One reference-image case: a display list fixture from the DisplayList
/// package, drawn at a scale factor, and how closely the result must match
/// the PNG committed in `Tests/Fixtures/ReferenceImages/`.
struct ReferenceImage: Sendable, CustomTestStringConvertible {
  /// The environment variable that, set to `1`, makes the tests write the
  /// reference images instead of comparing against them.
  static let recordingVariable = "RASTER_RECORD_REFERENCE_IMAGES"

  /// The fixture's file name without its extension.
  let name: String

  /// How many pixels per CSS pixel to draw at.
  let scale: Double

  /// How far a channel may be from the reference before its pixel counts as
  /// differing.
  let channelTolerance: Int

  /// The share of the image's pixels that may differ.
  let differingShare: Double

  var testDescription: String { fileName }

  /// The size every fixture is drawn for, in CSS pixels.
  static let size = Size(width: 400, height: 200)

  static let packageFolder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  static let fixturesFolder = packageFolder.appending(path: "../DisplayList/Tests/Fixtures")
  static let referencesFolder = packageFolder.appending(path: "Tests/Fixtures/ReferenceImages")
  static let failuresFolder = packageFolder.appending(path: ".build/reference-image-failures")

  static var isRecording: Bool {
    ProcessInfo.processInfo.environment[recordingVariable] == "1"
  }

  var fileName: String { "\(name)@\(Int(scale))x" }
  var referenceFile: URL { Self.referencesFolder.appending(path: "\(fileName).png") }

  func displayList() throws -> DisplayList {
    let file = Self.fixturesFolder.appending(path: "\(name).json")
    return try JSONDecoder().decode(DisplayList.self, from: Data(contentsOf: file))
  }

  /// Records the bitmap as the reference when recording; otherwise compares
  /// it with the reference and, on a mismatch, writes what was drawn and a
  /// picture of the difference to `.build/reference-image-failures/`.
  func check(_ actual: Bitmap) throws {
    if Self.isRecording {
      try PNGFile.write(actual, to: referenceFile)
      return
    }
    let expected = try PNGFile.read(referenceFile, scale: scale)
    guard expected.width == actual.width, expected.height == actual.height else {
      try PNGFile.write(actual, to: failureFile("actual"))
      Issue.record(
        "\(fileName): drew \(actual.width)x\(actual.height), reference is \(expected.width)x\(expected.height)"
      )
      return
    }

    let comparison = BitmapComparison(actual, expected, channelTolerance: channelTolerance)
    let allowed = Int(Double(actual.width * actual.height) * differingShare)
    guard comparison.differingPixels > allowed else { return }

    try PNGFile.write(actual, to: failureFile("actual"))
    try PNGFile.write(comparison.difference, to: failureFile("difference"))
    Issue.record(
      """
      \(fileName): \(comparison.differingPixels) pixels differ by more than \(channelTolerance) \
      (allowed \(allowed)); largest channel difference \(comparison.largestChannelDifference). \
      See \(Self.failuresFolder.path()).
      """
    )
  }

  private func failureFile(_ kind: String) -> URL {
    Self.failuresFolder.appending(path: "\(fileName).\(kind).png")
  }
}
