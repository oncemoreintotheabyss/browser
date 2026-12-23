import ScriptEngineInterface

/// Native functions that read MIME types with the page's ``MIMETypeParsing``, for the `Body`
/// mixin's `blob()` and `formData()`.
///
/// https://fetch.spec.whatwg.org/#concept-header-extract-mime-type
extension DOMBindings {
  func installMIMETypeFunctions() {
    define("hasMIMETypeParsing") { [unowned self] _ in .boolean(self.host.mimeTypes != nil) }
    // The MIME type of a combined `Content-Type` value as its essence, its serialization,
    // then each parameter's name and value; nothing when there is none.
    define("extractMIMEType") { [unowned self] arguments in
      guard let mimeType = self.host.mimeTypes?.extract(fromContentType: arguments.string(0))
      else { return .strings([]) }
      let parameters = mimeType.parameters.sorted { $0.key < $1.key }
        .flatMap { [$0.key, $0.value] }
      return .strings([mimeType.essence, mimeType.serialized] + parameters)
    }
    // An author's `Content-Type` with its charset rewritten to UTF-8, or null when it stays.
    define("charsetRewrittenToUTF8") { [unowned self] arguments in
      .string(self.host.mimeTypes?.charsetRewrittenToUTF8(inContentType: arguments.string(0)))
    }
  }
}
