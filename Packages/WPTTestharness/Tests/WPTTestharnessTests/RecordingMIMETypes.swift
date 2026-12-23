import ScriptEngineInterface

/// A MIME type parser that parses nothing and keeps every `Content-Type` value it was asked
/// to extract from: enough to show which value a page's script is decoded by.
final class RecordingMIMETypes: MIMETypeParsing {
  private(set) var contentTypes: [String] = []

  func extract(fromContentType value: String) -> ParsedMIMEType? {
    contentTypes.append(value)
    return nil
  }

  func charsetRewrittenToUTF8(inContentType value: String) -> String? {
    nil
  }
}
