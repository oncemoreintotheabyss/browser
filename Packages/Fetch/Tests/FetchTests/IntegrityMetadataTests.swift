import Testing

@testable import Fetch

@Suite struct IntegrityMetadataTests {
  /// SHA-256 of `top`.
  static let topSHA256 = "KHIDZcXnR2oBHk9DrAA+5fFiR6JjudYjqoXtMR1zvzk="
  static let top = Array("top".utf8)

  @Test func parsesHashesAndSkipsUnknownAlgorithms() {
    let parsed = IntegrityMetadata.parse("sha256-abc?opt md5-xyz  SHA384-def sha512")
    #expect(parsed.map(\.algorithm) == [.sha256, .sha384, .sha512])
    #expect(parsed.map(\.value) == ["abc", "def", ""])
  }

  @Test func keepsTheValueAfterTheFirstHyphen() {
    #expect(IntegrityMetadata.parse("sha512-a-b_c").map(\.value) == ["a-b_c"])
  }

  @Test func theStrongestAreTheItemsOfTheStrongestAlgorithm() {
    let parsed = IntegrityMetadata.parse("sha256-a sha512-b sha384-c sha512-d")
    #expect(IntegrityMetadata.strongest(parsed).map(\.value) == ["b", "d"])
  }

  @Test func emptyOrUnknownMetadataMatchesAnything() {
    #expect(IntegrityMetadata.matches(Self.top, metadata: ""))
    #expect(IntegrityMetadata.matches(Self.top, metadata: "md5-anything"))
  }

  @Test func matchesTheDigest() {
    #expect(IntegrityMetadata.matches(Self.top, metadata: "sha256-" + Self.topSHA256))
    #expect(!IntegrityMetadata.matches(Array("tops".utf8), metadata: "sha256-" + Self.topSHA256))
  }

  @Test func onlyTheStrongestAlgorithmCounts() {
    let invalidSHA512 = "sha512-AAAA"
    #expect(
      !IntegrityMetadata.matches(Self.top, metadata: "sha256-\(Self.topSHA256) \(invalidSHA512)"))
  }

  @Test func acceptsBase64URLAndMissingPadding() {
    let unpadded = String(Self.topSHA256.dropLast())
    #expect(IntegrityMetadata.matches(Self.top, metadata: "sha256-" + unpadded))
    let url = Self.topSHA256.replacing("+", with: "-").replacing("/", with: "_")
    #expect(IntegrityMetadata.matches(Self.top, metadata: "sha256-" + url))
  }
}
