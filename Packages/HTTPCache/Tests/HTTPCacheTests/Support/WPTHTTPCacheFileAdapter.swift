import ConformanceRunner

/// A web-platform-tests `fetch/http-cache` file's cases for the ratchet, by test name. An
/// erratum's `corrected` is the whole test as it should read.
struct WPTHTTPCacheFileAdapter: SuiteAdapter {
  var file: WPTHTTPCacheFile

  func cases() -> [TestCase<WPTHTTPCacheTest>] {
    file.tests.map { TestCase(id: $0.name, input: $0) }
  }

  func corrected(_ testCase: TestCase<WPTHTTPCacheTest>, by erratum: Erratum) throws
    -> TestCase<WPTHTTPCacheTest>?
  {
    try erratum.corrected(as: WPTHTTPCacheTest.self).map { TestCase(id: testCase.id, input: $0) }
  }
}
