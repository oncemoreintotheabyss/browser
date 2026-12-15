import ConformanceRunner

/// A cache-tests suite file's cases for the ratchet: the tests a browser's cache runs, by
/// test id. An erratum's `corrected` is the whole test as it should read.
struct CacheTestsSuiteAdapter: SuiteAdapter {
  var suite: CacheTestsSuite

  func cases() -> [TestCase<CacheTest>] {
    suite.tests.filter(\.isForBrowsers).map { TestCase(id: $0.id, input: $0) }
  }

  func corrected(_ testCase: TestCase<CacheTest>, by erratum: Erratum) throws -> TestCase<
    CacheTest
  >? {
    try erratum.corrected(as: CacheTest.self).map { TestCase(id: testCase.id, input: $0) }
  }
}
