import Testing
import WPTPageFetching

/// web-platform-tests' `FileAPI/` files that test `Blob`, `File`, and `FileReader`, run whole
/// through `WPTTestharness` as `WPTFetchClassesTests` runs `fetch/api/`: in JavaScriptCore, where
/// the bindings' `Blob`, `File`, and `FormData` apply this package's header rules and
/// `FormEncoding`'s encodings, and `blob:` URLs are the realm's blob URL store's. The files
/// whose every subtest needs workers or popups are not run yet
/// (`WPTNotRunYetTests` counts them).
@Suite(
  .enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"),
  .timeLimit(WPTPageSlots.suiteTimeLimit))
struct WPTFileAPITests {
  static let files = [
    "FileAPI/Blob-methods-from-detached-frame.html",
    "FileAPI/FileReader/progress_event_bubbles_cancelable.html",
    "FileAPI/blob/Blob-array-buffer-data-isolation.html",
    "FileAPI/blob/Blob-array-buffer.any.js",
    "FileAPI/blob/Blob-bytes.any.js",
    "FileAPI/blob/Blob-constructor-detached-buffer.any.js",
    "FileAPI/blob/Blob-constructor-dom.window.js",
    "FileAPI/blob/Blob-constructor-endings.any.js",
    "FileAPI/blob/Blob-constructor-endings.html",
    "FileAPI/blob/Blob-constructor.any.js",
    "FileAPI/blob/Blob-newobject.any.js",
    "FileAPI/blob/Blob-slice-overflow.any.js",
    "FileAPI/blob/Blob-slice.any.js",
    "FileAPI/blob/Blob-stream.any.js",
    "FileAPI/blob/Blob-text.any.js",
    "FileAPI/blob/Blob-textStream.any.js",
    "FileAPI/file/File-constructor-endings.any.js",
    "FileAPI/file/File-constructor-endings.html",
    "FileAPI/file/File-constructor.any.js",
    "FileAPI/file/File-lastModified.html",
    "FileAPI/file/send-file-formdata-controls.any.js",
    "FileAPI/file/send-file-formdata-punctuation.any.js",
    "FileAPI/file/send-file-formdata-utf-8.any.js",
    "FileAPI/file/send-file-formdata.any.js",
    "FileAPI/fileReader.any.js",
    "FileAPI/filelist-section/filelist.html",
    "FileAPI/historical.https.html",
    "FileAPI/idlharness.any.js",
    "FileAPI/idlharness.html",
    "FileAPI/reading-data-section/Determining-Encoding.any.js",
    "FileAPI/reading-data-section/FileReader-event-handler-attributes.any.js",
    "FileAPI/reading-data-section/FileReader-multiple-reads.any.js",
    "FileAPI/reading-data-section/filereader_abort.any.js",
    "FileAPI/reading-data-section/filereader_error.any.js",
    "FileAPI/reading-data-section/filereader_events.any.js",
    "FileAPI/reading-data-section/filereader_readAsArrayBuffer.any.js",
    "FileAPI/reading-data-section/filereader_readAsBinaryString.any.js",
    "FileAPI/reading-data-section/filereader_readAsDataURL.any.js",
    "FileAPI/reading-data-section/filereader_readAsDataURL.html",
    "FileAPI/reading-data-section/filereader_readAsText.any.js",
    "FileAPI/reading-data-section/filereader_readAsText_blob_type_charset.any.js",
    "FileAPI/reading-data-section/filereader_readystate.any.js",
    "FileAPI/reading-data-section/filereader_result.any.js",
    "FileAPI/unicode.any.js",
    "FileAPI/url/cross-global-revoke.sub.html",
    "FileAPI/url/multi-global-origin-serialization.sub.html",
    "FileAPI/url/sandboxed-iframe.html",
    "FileAPI/url/unicode-origin.sub.html",
    "FileAPI/url/url-charset.window.js",
    "FileAPI/url/url-format.any.js",
    "FileAPI/url/url-in-tags-revoke.window.js",
    "FileAPI/url/url-in-tags.window.js",
    "FileAPI/url/url-lifetime.html",
    "FileAPI/url/url-reload.window.js",
    "FileAPI/url/url-with-fetch.any.js",
    "FileAPI/url/url-with-xhr.any.js",
  ]

  @MainActor
  @Test(arguments: files)
  func file(path: String) async throws {
    try await WPTPageRun(path: path).check()
  }
}
