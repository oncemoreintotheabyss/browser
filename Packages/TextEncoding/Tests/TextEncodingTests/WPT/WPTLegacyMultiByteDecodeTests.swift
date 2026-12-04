import Testing

/// The web-platform-tests legacy multi-byte decoding tests
/// (`encoding/legacy-mb-*/*/*-decode*.html`), driven by the manifests in
/// `Tests/Fixtures/WPTData/`. The HTML resources are read from `Suites/wpt`.
@Suite struct WPTLegacyMultiByteDecodeTests {
  @Test func thereAreManifests() {
    #expect(!LegacyDecodeManifest.paths.isEmpty)
  }

  @Test(arguments: LegacyDecodeManifest.paths)
  func characters(manifestPath: String) throws {
    let manifest = try LegacyDecodeManifest(path: manifestPath)
    let mappings = manifest.encoderMappings ?? [:]
    for file in manifest.characterFiles {
      let spans = try WPTSpanFile(path: "\(manifest.folder)/\(file.resource)").spans
      #expect(!spans.isEmpty)
      let results = spans.map { span in
        let codePoint = span.codePoint ?? ""
        let expected = Hexadecimal.normalized(mappings[codePoint] ?? codePoint)
        let actual = Hexadecimal.scalars(span.text)
        return ConformanceCaseResult(
          name: "U+\(codePoint) \(span.bytes ?? "")",
          failure: actual == expected ? nil : "expected \(expected), got \(actual)"
        )
      }
      let upstream = "encoding/\(manifest.folder)/\(file.upstream)"
      try ConformanceRatchet(upstream: upstream).check(results)
    }
  }

  @Test(arguments: LegacyDecodeManifest.paths)
  func errors(manifestPath: String) throws {
    let manifest = try LegacyDecodeManifest(path: manifestPath)
    for file in manifest.errorFiles {
      let spans = try WPTSpanFile(path: "\(manifest.folder)/\(file.resource)").spans
      try #require(spans.count >= file.cases.count)
      let results = zip(file.cases, spans).map { testCase, span in
        let expected = Hexadecimal.normalized(testCase.expected)
        let actual = Hexadecimal.scalars(span.text)
        return ConformanceCaseResult(
          name: testCase.name,
          failure: actual == expected ? nil : "expected \(expected), got \(actual)"
        )
      }
      let upstream = "encoding/\(manifest.folder)/\(file.upstream)"
      try ConformanceRatchet(upstream: upstream).check(results)
    }
  }
}
