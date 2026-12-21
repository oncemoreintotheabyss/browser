import Testing
import WPTPageFetching

/// web-platform-tests' `FileAPI/` files that test `Blob` and `File`, a body's types, run whole
/// through `WPTTestharness` as `WPTFetchClassesTests` runs `fetch/api/`: in JavaScriptCore, where
/// the bindings' `Blob`, `File`, and `FormData` apply this package's header rules and
/// `FormEncoding`'s encodings. The files whose every subtest needs `FileReader`, `blob:` URLs,
/// frames, or workers are not run yet (`WPTNotRunYetTests` counts them), nor is
/// `File-lastModified.html`, which waits for `Date.now()` to pass a page's virtual clock (#1907).
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"), .timeLimit(.minutes(5)))
struct WPTFileAPITests {
  static let files = [
    "FileAPI/blob/Blob-array-buffer.any.js",
    "FileAPI/blob/Blob-bytes.any.js",
    "FileAPI/blob/Blob-constructor-endings.any.js",
    "FileAPI/blob/Blob-constructor.any.js",
    "FileAPI/blob/Blob-newobject.any.js",
    "FileAPI/blob/Blob-slice-overflow.any.js",
    "FileAPI/blob/Blob-slice.any.js",
    "FileAPI/blob/Blob-text.any.js",
    "FileAPI/file/File-constructor-endings.any.js",
    "FileAPI/file/File-constructor.any.js",
    "FileAPI/file/send-file-formdata-controls.any.js",
    "FileAPI/file/send-file-formdata-punctuation.any.js",
    "FileAPI/file/send-file-formdata-utf-8.any.js",
    "FileAPI/file/send-file-formdata.any.js",
    "FileAPI/historical.https.html",
    "FileAPI/idlharness.any.js",
    "FileAPI/unicode.any.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
