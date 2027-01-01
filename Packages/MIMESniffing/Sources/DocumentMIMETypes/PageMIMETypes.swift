import MIMESniffing
public import ScriptEngineInterface

/// `MIMESniffing`'s "extract a MIME type", as a page's `blob()` and `formData()` ask for it
/// through `ScriptEngineInterface`'s seam.
public struct PageMIMETypes: MIMETypeParsing {
  public init() {}

  public func extract(fromContentType value: String) -> ParsedMIMEType? {
    guard let mimeType = MIMEType.extract(fromContentType: value) else { return nil }
    var parameters: [String: String] = [:]
    for parameter in mimeType.parameters where parameters[parameter.name] == nil {
      parameters[parameter.name] = parameter.value
    }
    return ParsedMIMEType(
      essence: mimeType.essence, parameters: parameters, serialized: mimeType.serialized)
  }

  public func charsetRewrittenToUTF8(inContentType value: String) -> String? {
    guard var mimeType = MIMEType(parsing: value),
      let index = mimeType.parameters.firstIndex(where: { $0.name == "charset" }),
      mimeType.parameters[index].value.lowercased() != "utf-8"
    else { return nil }
    mimeType.parameters[index].value = "UTF-8"
    return mimeType.serialized
  }
}
