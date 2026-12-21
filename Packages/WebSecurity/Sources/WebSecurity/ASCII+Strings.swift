/// The Infra standard's ASCII string operations on Unicode scalars and strings, for header
/// values and directives. The byte-level ones the structured field parser uses are beside it.
///
/// https://infra.spec.whatwg.org/#strings
extension ASCII {
  /// Whether two strings are equal after ASCII lowercasing.
  static func caseInsensitiveEquals(_ first: some StringProtocol, _ second: some StringProtocol)
    -> Bool
  {
    first.lowercased() == second.lowercased()
  }
}
