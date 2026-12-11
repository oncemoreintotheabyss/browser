import Testing
import WebURL

/// Runs upstream's `url-setters-stripping.any.js`, whose loop is written out
/// in `SettersStrippingCases`: C0 controls at the start, middle, and end of a
/// setter's value, which the setters strip, encode, or reject.
@Suite struct URLSettersStrippingConformanceTests {
  /// Upstream's searchParams subtests, six per scheme and code point, need a
  /// `URLSearchParams`, which is out of this package's scope.
  static let searchParamsSubtests = 60

  @Test func urlSettersStrippingAnyJS() throws {
    let cases = SettersStrippingCases.schemes.flatMap { scheme in
      SettersStrippingCases.codePoints.flatMap { codePoint in
        SettersStrippingCases(scheme: scheme, codePoint: codePoint).all
      }
    }
    let results = cases.map { ConformanceRatchet.Result(name: $0.name, passed: $0.passes()) }

    #expect(results.count == 260)
    #expect(Set(results.map(\.name)).count == results.count)
    try ConformanceRatchet(upstreamFile: "url-setters-stripping.any.js")
      .verify(results, upstreamTotal: results.count + Self.searchParamsSubtests)
  }
}
