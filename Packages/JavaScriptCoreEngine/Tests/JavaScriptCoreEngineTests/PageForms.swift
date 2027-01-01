import FormEncoding
import ScriptEngineInterface

/// `FormEncoding`'s urlencoded parser and serializer and its `multipart/form-data` encoding,
/// as a page's `URLSearchParams` and form bodies ask for them through
/// `ScriptEngineInterface`'s seam. Real rather than a fake, so that the bindings' tests
/// check what a page gets.
struct PageForms: FormEntryEncoding {
  func parseURLEncoded(_ input: [UInt8]) -> [NameValuePair] {
    URLSearchParams(urlEncoded: input).list.map { NameValuePair(name: $0.name, value: $0.value) }
  }

  func serializeURLEncoded(_ pairs: [NameValuePair]) -> String {
    URLSearchParams(pairs.map { URLSearchParams.Pair(name: $0.name, value: $0.value) }).serialized
  }

  func encodeMultipart(_ entries: [FormDataEntry]) -> MultipartBody {
    let form = MultipartForm(entries.map(Self.formEntry))
    return MultipartBody(boundary: form.boundary, bytes: form.body)
  }

  func encodeSubmission(
    of entries: [FormDataEntry], as encodingType: FormEncodingType
  ) -> POSTResource {
    let entries = entries.map(Self.formEntry)
    switch encodingType {
    case .multipart:
      let form = MultipartForm(entries)
      return POSTResource(body: form.body, contentType: form.contentType)
    case .plainText:
      return POSTResource(
        body: Array(PlainTextForm(entries).body.utf8), contentType: PlainTextForm.contentType)
    case .urlEncoded:
      return POSTResource(
        body: Array(URLEncodedForm(entries).body.utf8), contentType: URLEncodedForm.contentType)
    }
  }

  private static func formEntry(_ entry: FormDataEntry) -> FormEntry {
    switch entry.value {
    case .string(let value):
      FormEntry(name: entry.name, value: value)
    case .file(let name, let type, let bytes):
      FormEntry(name: entry.name, file: FormFile(name: name, type: type, bytes: bytes))
    }
  }
}
