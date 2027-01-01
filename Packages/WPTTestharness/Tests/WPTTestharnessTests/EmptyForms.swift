import ScriptEngineInterface

/// Form encodings of nothing: FormEncoding's real ones cannot be used here, since its own
/// tests depend on this package.
struct EmptyForms: FormEntryEncoding {
  func parseURLEncoded(_ input: [UInt8]) -> [NameValuePair] { [] }

  func serializeURLEncoded(_ pairs: [NameValuePair]) -> String { "" }

  func encodeMultipart(_ entries: [FormDataEntry]) -> MultipartBody {
    MultipartBody(boundary: "", bytes: [])
  }

  func encodeSubmission(
    of entries: [FormDataEntry], as encodingType: FormEncodingType
  ) -> POSTResource {
    POSTResource(body: [], contentType: encodingType.rawValue)
  }
}
