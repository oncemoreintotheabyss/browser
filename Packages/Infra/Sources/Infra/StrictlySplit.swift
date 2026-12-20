/// Infra's strict split: the tokens between each occurrence of a delimiter, kept as they are.
/// Unlike splitting on ASCII whitespace or on commas, no token is stripped or dropped, so an
/// empty string gives one empty token and a trailing delimiter gives an empty token after it.
///
/// https://infra.spec.whatwg.org/#strictly-split
extension String {
  /// The tokens between each `delimiter`, empty ones included.
  ///
  /// https://infra.spec.whatwg.org/#strictly-split
  public func strictlySplit(on delimiter: Unicode.Scalar) -> [String] {
    unicodeScalars.split(separator: delimiter, omittingEmptySubsequences: false).map(String.init)
  }
}
