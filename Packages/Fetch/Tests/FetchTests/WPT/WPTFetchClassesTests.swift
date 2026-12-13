import ConformanceRunner
import DOM
import DocumentParser
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Testing
import WPTSubtests
import WPTTestharness

/// The `fetch/api/` files that test the `Headers`, `Request`, and `Response` classes and their
/// bodies, run as a browser would: through `WPTTestharness`, in JavaScriptCore with the DOM
/// bindings and upstream's `testharness.js`, the classes applying this package's header rules
/// (`PageHeaderRules`) and `WebURL`'s parser (`PageURLs`). Subtests that call `fetch()`, or
/// need `TextDecoder`, BYOB readers, or `pipeTo()`, fail until the realm has them. A subtest
/// `WPTSubtestCounter` counts beyond those the page registered fails, so a file's total does
/// not shrink.
@Suite struct WPTFetchClassesTests {
  static let files = [
    "fetch/api/abort/request.any.js",
    "fetch/api/body/formdata.any.js",
    "fetch/api/body/mime-type.any.js",
    "fetch/api/body/textstream.any.js",
    "fetch/api/headers/header-forbidden-compression-dictionary.tentative.any.js",
    "fetch/api/headers/header-setcookie.any.js",
    "fetch/api/headers/headers-basic.any.js",
    "fetch/api/headers/headers-casing.any.js",
    "fetch/api/headers/headers-combine.any.js",
    "fetch/api/headers/headers-errors.any.js",
    "fetch/api/headers/headers-forbidden-override.any.js",
    "fetch/api/headers/headers-no-cors.any.js",
    "fetch/api/headers/headers-normalize.any.js",
    "fetch/api/headers/headers-record.any.js",
    "fetch/api/headers/headers-structure.any.js",
    "fetch/api/request/forbidden-method.any.js",
    "fetch/api/request/request-clone-readable-stream-body.any.js",
    "fetch/api/request/request-constructor-init-body-override.any.js",
    "fetch/api/request/request-consume-empty.any.js",
    "fetch/api/request/request-consume.any.js",
    "fetch/api/request/request-disturbed.any.js",
    "fetch/api/request/request-error.any.js",
    "fetch/api/request/request-headers.any.js",
    "fetch/api/request/request-init-002.any.js",
    "fetch/api/request/request-init-contenttype.any.js",
    "fetch/api/request/request-init-stream.any.js",
    "fetch/api/request/request-keepalive.any.js",
    "fetch/api/request/request-structure.any.js",
    "fetch/api/response/response-blob-realm.any.js",
    "fetch/api/response/response-clone.any.js",
    "fetch/api/response/response-consume-empty.any.js",
    "fetch/api/response/response-consume-stream.any.js",
    "fetch/api/response/response-error-from-stream.any.js",
    "fetch/api/response/response-error.any.js",
    "fetch/api/response/response-from-stream.any.js",
    "fetch/api/response/response-init-001.any.js",
    "fetch/api/response/response-init-002.any.js",
    "fetch/api/response/response-init-contenttype.any.js",
    "fetch/api/response/response-static-error.any.js",
    "fetch/api/response/response-static-json.any.js",
    "fetch/api/response/response-static-redirect.any.js",
    "fetch/api/response/response-stream-bad-chunk.any.js",
    "fetch/api/response/response-stream-disturbed-1.any.js",
    "fetch/api/response/response-stream-disturbed-2.any.js",
    "fetch/api/response/response-stream-disturbed-3.any.js",
    "fetch/api/response/response-stream-disturbed-4.any.js",
    "fetch/api/response/response-stream-disturbed-5.any.js",
    "fetch/api/response/response-stream-disturbed-6.any.js",
    "fetch/api/response/response-stream-disturbed-by-pipe.any.js",
    "fetch/api/response/response-stream-with-broken-then.any.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) throws {
    let suite = Fixtures.package.appending(path: "Suites/wpt")
    let results = try TestharnessPage(path: path, root: suite).run(
      engine: JavaScriptCoreEngine(), selectors: NoPageSelectors(),
      computedStyle: NoPageComputedStyle(), headerRules: PageHeaderRules(), urls: PageURLs())
    let counted = try WPTSubtestCounter().count(WPTTestFile(path: path, suiteFolder: suite))
    let run = results.caseResults.filter(\.outcome.isRun)
    let notRegistered = counted.names.dropFirst(results.subtests.count).map {
      CaseResult(id: $0.isEmpty ? "(unnamed)" : $0, outcome: .error("not registered"))
    }
    let outcomes = (run + notRegistered).map {
      (name: Ratchet.escaped($0.id), passed: !$0.outcome.isFailure)
    }
    try Ratchet(upstreamPath: "wpt/" + path).check(outcomes)
  }
}

/// No selectors: the fetch() API's pages do not query the document.
private struct NoPageSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// No computed style: the fetch() API's pages do not read it.
private struct NoPageComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}
