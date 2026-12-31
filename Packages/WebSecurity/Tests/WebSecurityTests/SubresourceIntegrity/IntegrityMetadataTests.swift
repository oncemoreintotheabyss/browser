import Testing
import WebSecurity

@Suite struct IntegrityMetadataTests {
  /// SHA-256 of `top`.
  static let topSHA256 = "KHIDZcXnR2oBHk9DrAA+5fFiR6JjudYjqoXtMR1zvzk="
  static let top = Array("top".utf8)

  @Test func parsesHashesAndSkipsUnknownAlgorithms() {
    let parsed = IntegrityMetadata.parse("sha256-abc?opt md5-xyz  SHA384-def")
    #expect(parsed.map(\.algorithm) == [.sha256, .sha384])
    #expect(parsed.map(\.value) == ["abc", "def"])
  }

  /// As browsers do, not as the editor's draft says (#2494): an empty or malformed value drops
  /// its expression, so metadata with no valid item is none.
  @Test(arguments: ["sha256", "sha256-", "sha256-...", "-sha256", "sha256?-abc", "-?", "sha256-a"])
  func dropsAHashWhoseValueIsNotBase64(metadata: String) {
    #expect(IntegrityMetadata.parse(metadata).isEmpty)
    #expect(!IntegrityMetadata.hasValidItem(metadata))
  }

  @Test func keepsTheValueAfterTheFirstHyphen() {
    #expect(IntegrityMetadata.parse("sha512-ab-c_d").map(\.value) == ["ab-c_d"])
  }

  @Test func theStrongestAreTheItemsOfTheStrongestAlgorithm() {
    let parsed = IntegrityMetadata.parse("sha256-aa sha512-bb sha384-cc sha512-dd")
    #expect(IntegrityMetadata.strongest(parsed).map(\.value) == ["bb", "dd"])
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
