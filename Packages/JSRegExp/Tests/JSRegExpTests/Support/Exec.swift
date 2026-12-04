@testable import JSRegExp

/// The result of `/pattern/flags.exec(input)` as the captured strings, nil for an undefined
/// capture, or nil for no match.
func exec(
  _ pattern: String, _ flags: String = "", _ input: String, lastIndex: Int = 0
) throws -> [String?]? {
  let codeUnits = Array(input.utf16)
  let matcher = JSRegExpMatcher(pattern: try parse(pattern, flags))
  guard let match = try matcher.exec(codeUnits, lastIndex: lastIndex) else { return nil }
  return match.captures.map { range in
    range.map { String(decoding: codeUnits[$0], as: UTF16.self) }
  }
}

/// The index of the match of `/pattern/flags.exec(input)`, or nil for no match.
func matchIndex(
  _ pattern: String, _ flags: String = "", _ input: String, lastIndex: Int = 0
) throws -> Int? {
  let matcher = JSRegExpMatcher(pattern: try parse(pattern, flags))
  return try matcher.exec(Array(input.utf16), lastIndex: lastIndex)?.range.lowerBound
}

/// `/pattern/flags.test(input)`.
func test(_ pattern: String, _ flags: String = "", _ input: String) throws -> Bool {
  try exec(pattern, flags, input) != nil
}
