/// What "extract a length" finds in a header list's `Content-Length`.
enum ExtractedLength: Equatable {
  /// No `Content-Length`, or one that is not a length: the body's length is not known.
  case none
  case length(Int)
  /// Values that disagree.
  case failure
}

extension HeaderList {
  /// "Extract a length": the Fetch standard's processing model for `Content-Length`, which
  /// replaces HTTP's because HTTP's is not compatible with web content. A value that is not a
  /// run of ASCII digits is no length, not an error.
  ///
  /// https://fetch.spec.whatwg.org/#header-list-extract-a-length
  func extractLength() -> ExtractedLength {
    guard let values = getDecodeAndSplit("Content-Length"), let candidate = values.first else {
      return .none
    }
    guard values.allSatisfy({ $0 == candidate }) else { return .failure }
    let isDigits = candidate.utf8.allSatisfy {
      (UInt8(ascii: "0")...UInt8(ascii: "9")).contains($0)
    }
    guard !candidate.isEmpty, isDigits else { return .none }
    // A length too large for `Int` cannot frame a body; it is treated as values that disagree.
    guard let length = Int(candidate) else { return .failure }
    return .length(length)
  }

  /// The length "extract a length" finds, or nil when it finds none or fails.
  ///
  /// https://fetch.spec.whatwg.org/#header-list-extract-a-length
  public var extractedLength: Int? {
    guard case .length(let length) = extractLength() else { return nil }
    return length
  }
}
