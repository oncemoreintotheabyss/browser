import MIMESniffing
import ScriptEngineInterface

/// `MIMESniffing`'s "extract a MIME type", as a page's `blob()` and `formData()` ask for it
/// through `ScriptEngineInterface`'s seam.
struct PageMIMETypes: MIMETypeParsing {
  func extract(fromContentType value: String) -> ParsedMIMEType? {
    guard let mimeType = MIMEType.extract(fromContentType: value) else { return nil }
    var parameters: [String: String] = [:]
    for parameter in mimeType.parameters where parameters[parameter.name] == nil {
      parameters[parameter.name] = parameter.value
    }
    return ParsedMIMEType(
      essence: mimeType.essence, parameters: parameters, serialized: mimeType.serialized)
  }
}
