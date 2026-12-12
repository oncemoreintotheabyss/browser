import Foundation
import Testing
import WPTSubtests

/// The web-platform-tests `css/selectors` files that check matching with
/// `querySelector()`, `querySelectorAll()`, `matches()`, or `closest()` on
/// a page their scripts never change, run from the pinned checkout.
///
/// Each page is parsed by `DocumentParser` into a `DOMTree`, and its
/// scripts, the inline ones and the ones it loads, are run by
/// ``PageScriptInterpreter``. The subtests are as many as `WPTSubtestCounter`
/// counts; one that the interpreter does not run to the end, for any
/// reason, fails.
///
/// `heading.html` is not run: it builds its subtests in a loop over its
/// elements, reading `outerHTML` for their names, and needs `:heading`.
struct WPTSelectorMatchingTests {
  static let files: [String] = [
    "css/selectors/attribute-selector-escape.html",
    "css/selectors/class-prefix-selector-has-matching.tentative.html",
    "css/selectors/class-prefix-selector-matching-quirks.tentative.html",
    "css/selectors/class-prefix-selector-matching.tentative.html",
    "css/selectors/class-prefix-selector-queryselector.tentative.html",
    "css/selectors/dir-selector-querySelector.html",
    "css/selectors/first-child.html",
    "css/selectors/has-argument-with-explicit-scope.html",
    "css/selectors/has-basic.html",
    "css/selectors/has-relative-argument.html",
    "css/selectors/is-where-basic.html",
    "css/selectors/is-where-not.html",
    "css/selectors/last-child.html",
    "css/selectors/missing-right-token.html",
    "css/selectors/parsing/parse-has-disallow-nesting-has-inside-has.html",
    "css/selectors/pseudo-enabled-disabled.html",
    "css/selectors/query/query-is.html",
    "css/selectors/query/query-where.html",
    "css/selectors/selector-after-font-family.html",
    "css/selectors/selectors-4/lang-singleton-subtag-matching.html",
  ]

  @Test(arguments: files)
  func matchingFile(path: String) throws {
    let file = WPTTestFile(path: path, suiteFolder: ConformanceRatchet.suite)
    let page = try TestPage(path: path, suite: ConformanceRatchet.suite)
    let interpreter = PageScriptInterpreter(page: page)
    for script in try file.scripts() {
      if let source = script.source {
        interpreter.run(source)
      }
    }

    let results = Self.results(interpreter, counted: try WPTSubtestCounter().count(file))
    var failures: Set<String> = []
    for (name, failure) in results {
      guard let failure else { continue }
      failures.insert(name)
      if ProcessInfo.processInfo.environment["SELECTORS_WPT_VERBOSE"] != nil {
        print("\(path): \(name): \(failure)")
      }
    }
    try ConformanceRatchet.check(path: path, cases: results.map(\.name), failures: failures)
  }

  /// Every subtest of the file, by name, with why it failed or `nil`.
  ///
  /// The counter and the interpreter run the same scripts, so their
  /// subtests line up in order. The interpreter's names are used where it
  /// has them: the counter's stand-in DOM is empty, so a name built from an
  /// element (`target.textContent`, `scope.id`) comes out wrong there. A
  /// subtest only the counter reached is one the interpreter did not run,
  /// and fails.
  static func results(_ interpreter: PageScriptInterpreter, counted: WPTSubtestCount)
    -> [(name: String, failure: String?)]
  {
    let run = interpreter.results
    #expect(
      run.count <= counted.count || !counted.isExact,
      "the interpreter ran more subtests than the counter counts")
    let notRun = counted.names.dropFirst(run.count).map { name in
      // testharness.js names a test that has no name after the title.
      (name: name.isEmpty ? interpreter.page.title : name, failure: "not run" as String?)
    }
    return (run + notRun).map { (lineSafe($0.name), $0.failure) }
  }

  /// A subtest's name with line breaks written as `\n`, so that it fits on
  /// one line of an expected-failure list.
  static func lineSafe(_ name: String) -> String {
    name.replacing("\n", with: "\\n")
  }
}
