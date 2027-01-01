import ScriptEngineInterface

/// Native functions that encode and parse forms with the page's ``FormEntryEncoding``, for
/// `URLSearchParams` and the `Body` mixin. A name-value list crosses as one flat array of
/// strings, name then value for each pair; bytes as a byte string, one code point per byte.
///
/// https://url.spec.whatwg.org/#concept-urlencoded
extension DOMBindings {
  func installFormFunctions() {
    define("hasFormEncoding") { [unowned self] _ in .boolean(self.host.forms != nil) }
    define("parseURLEncoded") { [unowned self] arguments in
      let bytes = ByteString.bytes(of: arguments.string(0))
      let pairs = self.host.forms?.parseURLEncoded(bytes) ?? []
      return .strings(pairs.flatMap { [$0.name, $0.value] })
    }
    define("serializeURLEncoded") { [unowned self] arguments in
      let flat = arguments.strings(0)
      let pairs = stride(from: 0, to: flat.count - 1, by: 2).map {
        NameValuePair(name: flat[$0], value: flat[$0 + 1])
      }
      return .string(self.host.forms?.serializeURLEncoded(pairs))
    }
    // `encodeMultipart(entries)`: five strings per entry, its name, then "string" and the
    // value, or "file" and the file's name, then its type and its bytes. Answers the
    // boundary and the body's bytes.
    define("encodeMultipart") { [unowned self] arguments in
      let entries = Self.formDataEntries(arguments.strings(0))
      guard let body = self.host.forms?.encodeMultipart(entries) else { return .strings([]) }
      return .strings([body.boundary, ByteString.string(of: body.bytes)])
    }
    // `encodeSubmission(entries, enctype)`: the entries as `encodeMultipart` takes them.
    // Answers the content type and the body's bytes.
    define("encodeSubmission") { [unowned self] arguments in
      let entries = Self.formDataEntries(arguments.strings(0))
      guard let encodingType = FormEncodingType(rawValue: arguments.string(1)),
        let post = self.host.forms?.encodeSubmission(of: entries, as: encodingType)
      else { return .strings([]) }
      return .strings([post.contentType, ByteString.string(of: post.body)])
    }
  }

  private static func formDataEntries(_ flat: [String]) -> [FormDataEntry] {
    stride(from: 0, to: flat.count - 4, by: 5).map { formDataEntry(Array(flat[$0..<$0 + 5])) }
  }

  private static func formDataEntry(_ fields: [String]) -> FormDataEntry {
    guard fields[1] == "file" else {
      return FormDataEntry(name: fields[0], value: .string(fields[2]))
    }
    let bytes = ByteString.bytes(of: fields[4])
    let file = FormDataEntry.Value.file(name: fields[2], type: fields[3], bytes: bytes)
    return FormDataEntry(name: fields[0], value: file)
  }
}
