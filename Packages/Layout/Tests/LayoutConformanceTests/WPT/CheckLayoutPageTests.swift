import ConformanceRunner
import Foundation
import Testing

/// How `CheckLayoutPage` tells a page it can check from one that needs scripting.
struct CheckLayoutPageTests {
  static let folder = PackageFolders(containing: #filePath).fixtures
    .appending(path: "check-layout")

  func outcome(of name: String) async throws -> CheckLayoutOutcome {
    try await CheckLayoutPage(file: Self.folder.appending(path: name), suiteRoot: Self.folder)
      .outcome()
  }

  @Test func checksAPageWhoseScriptsOnlyCallCheckLayout() async throws {
    let outcome = try await outcome(of: "checks-only.html")
    #expect(outcome == .checked(mismatches: ["div#wide data-expected-width: 60.0, got 70.0"]))
  }

  @Test func loadsImagesFromFilesBesideThePage() async throws {
    let outcome = try await outcome(of: "images.html")
    #expect(outcome == .checked(mismatches: ["img#missing data-expected-width: 10.0, got 0.0"]))
  }

  @Test func doesNotRunAPageWithNoChecksInItsMarkup() async throws {
    #expect(try await outcome(of: "no-checks.html") == .notRunYet(.noChecks))
  }

  @Test func doesNotRunAPageWhoseScriptChangesIt() async throws {
    #expect(try await outcome(of: "script-changes-page.html") == .notRunYet(.scripted))
  }

  @Test func doesNotRunAPageWhoseEventHandlerDoesMoreThanCheck() async throws {
    #expect(try await outcome(of: "handler-changes-page.html") == .notRunYet(.scripted))
  }

  @Test func doesNotRunAPageWithAScriptFileOfItsOwn() async throws {
    #expect(try await outcome(of: "script-file.html") == .notRunYet(.scripted))
  }
}
