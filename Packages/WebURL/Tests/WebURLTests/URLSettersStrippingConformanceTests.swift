import Testing
import WebURL

/// Runs upstream's `url-setters-stripping.any.js`, whose loop is written out
/// in `SettersStrippingCases` and `SettersStrippingSearchParamsCase`: C0
/// controls at the start, middle, and end of a setter's value, which the
/// setters strip, encode, or reject, and the query object that has to
/// reflect the resulting query.
@Suite struct URLSettersStrippingConformanceTests {
  @Test func urlSettersStrippingAnyJS() throws {
    let cases = SettersStrippingCases.schemes.flatMap { scheme in
      SettersStrippingCases.codePoints.flatMap { codePoint in
        SettersStrippingCases(scheme: scheme, codePoint: codePoint).all
      }
    }
    let searchParamsCases = SettersStrippingCases.schemes.flatMap { scheme in
      SettersStrippingCases.codePoints.flatMap { codePoint in
        SettersStrippingSearchParamsCase.all(scheme: scheme, codePoint: codePoint)
      }
    }
    let results =
      cases.map { ConformanceRatchet.Result(name: $0.name, passed: $0.passes()) }
      + searchParamsCases.map { ConformanceRatchet.Result(name: $0.name, passed: $0.passes()) }

    #expect(results.count == 320)
    #expect(Set(results.map(\.name)).count == results.count)
    try ConformanceRatchet(upstreamFile: "url-setters-stripping.any.js").verify(results)
  }
}
