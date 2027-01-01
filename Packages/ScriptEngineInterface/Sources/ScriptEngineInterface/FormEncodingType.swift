/// How a form's submission encodes its entries: an `enctype` attribute's keywords.
///
/// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#attr-fs-enctype
public enum FormEncodingType: String, CaseIterable, Sendable {
  case multipart = "multipart/form-data"
  case plainText = "text/plain"
  case urlEncoded = "application/x-www-form-urlencoded"
}
