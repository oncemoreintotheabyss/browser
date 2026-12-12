/// One of upstream's `url-setters-stripping.any.js` subtests that set
/// `search` and check that the query object reflects the resulting query,
/// whether or not it was obtained before.
struct SettersStrippingSearchParamsCase {
  var scheme: String
  var codePoint: UInt8
  var placement: SettersStrippingCases.Placement
  var searchParamsFirst: Bool

  /// Every subtest for one scheme and one code point.
  static func all(scheme: String, codePoint: UInt8) -> [Self] {
    SettersStrippingCases.Placement.allCases.flatMap { placement in
      [false, true].map { searchParamsFirst in
        Self(
          scheme: scheme,
          codePoint: codePoint,
          placement: placement,
          searchParamsFirst: searchParamsFirst
        )
      }
    }
  }

  var name: String {
    let digits = String(codePoint, radix: 16, uppercase: true)
    let reference = "U+" + String(repeating: "0", count: 4 - digits.count) + digits
    let obtained = searchParamsFirst ? "previously obtained " : ""
    return
      "Setting search with \(placement.rawValue) \(reference) updates \(obtained)searchParams (\(scheme):)"
  }

  func passes() -> Bool {
    let input = placement.place(String(UnicodeScalar(codePoint)))
    // Tab and newlines are stripped from the setter's value.
    let expected = [0x09, 0x0A, 0x0D].contains(codePoint) ? "test" : input
    guard var url = LinkedURL(SettersStrippingURL(scheme: scheme).serialized) else { return false }
    if searchParamsFirst {
      _ = url.searchParams
    }
    url.setSearch(input)
    return url.searchParams.list.map(\.name) == [expected]
      && url.searchParams.list.map(\.value) == [""]
  }
}
