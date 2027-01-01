/// The encodings of a form's entry list that a realm's classes need: the
/// `application/x-www-form-urlencoded` parser and serializer, for `URLSearchParams` and a
/// body's `formData()`, the `multipart/form-data` encoding of a `FormData` body, and a form
/// submission's body in the form's `enctype`.
///
/// The page supplies them, so that neither this seam nor a script engine depends on a form
/// encoding implementation.
///
/// https://url.spec.whatwg.org/#concept-urlencoded
/// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#multipart/form-data-encoding-algorithm
public protocol FormEntryEncoding {
  /// `input` parsed as `application/x-www-form-urlencoded`, with nothing removed from its
  /// start.
  ///
  /// https://url.spec.whatwg.org/#concept-urlencoded-parser
  func parseURLEncoded(_ input: [UInt8]) -> [NameValuePair]

  /// `pairs` serialized as `application/x-www-form-urlencoded`.
  ///
  /// https://url.spec.whatwg.org/#concept-urlencoded-serializer
  func serializeURLEncoded(_ pairs: [NameValuePair]) -> String

  /// `entries` encoded as `multipart/form-data`, with a new boundary.
  ///
  /// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#multipart/form-data-encoding-algorithm
  func encodeMultipart(_ entries: [FormDataEntry]) -> MultipartBody

  /// What submitting a form with `entries` posts when its `enctype` is `encodingType`. In the
  /// two encodings of name-value pairs, a file is its name and newlines are CR LF. The body
  /// of `urlEncoded` is also the query a GET submission gives its URL.
  ///
  /// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#submit-body
  func encodeSubmission(
    of entries: [FormDataEntry], as encodingType: FormEncodingType
  ) -> POSTResource
}

/// One name-value pair of an `application/x-www-form-urlencoded` list.
public struct NameValuePair: Equatable, Sendable {
  public var name: String
  public var value: String

  public init(name: String, value: String) {
    self.name = name
    self.value = value
  }
}

/// One entry of a `FormData`'s entry list: a name and a string or a file.
///
/// https://xhr.spec.whatwg.org/#concept-formdata-entry
public struct FormDataEntry: Equatable, Sendable {
  /// An entry's value.
  public enum Value: Equatable, Sendable {
    case string(String)
    /// A file: its name, its type (empty when unknown), and its bytes.
    case file(name: String, type: String, bytes: [UInt8])
  }

  public var name: String
  public var value: Value

  public init(name: String, value: Value) {
    self.name = name
    self.value = value
  }
}

/// A `multipart/form-data` body and the boundary between its parts.
public struct MultipartBody: Equatable, Sendable {
  public var boundary: String
  public var bytes: [UInt8]

  public init(boundary: String, bytes: [UInt8]) {
    self.boundary = boundary
    self.bytes = bytes
  }
}
