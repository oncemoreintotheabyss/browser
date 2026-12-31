import JavaScriptCore
import ScriptEngineInterface

extension DOMBindings {
  /// The blob a parsed `blob:` URL names in the realm's blob URL store (`BlobURLStore.js`), or
  /// nil: any other URL names none, nor does one whose blob was revoked.
  ///
  /// https://url.spec.whatwg.org/#concept-url-blob-entry
  func blobURLEntry(of url: String) -> ResourceBlob? {
    guard url.hasPrefix("blob:"), shared.hasProperty("resolveBlobURL"),
      let entry = shared.invokeMethod("resolveBlobURL", withArguments: [url]), entry.isObject,
      let fields = shared.invokeMethod("blobURLEntryFields", withArguments: [entry]),
      let type = fields.atIndex(0)?.toString(), let bytes = fields.atIndex(1)?.toString()
    else { return nil }
    return ResourceBlob(bytes: ByteString.bytes(of: bytes), type: type)
  }
}
