import FormEncoding
import Testing

/// One subtest of a web-platform-tests file, ported by hand: its upstream
/// name, and its assertions as a function that says whether they all hold.
///
/// Arguments the JavaScript passes through WebIDL are written as WebIDL
/// would convert them: a number or `null` given for a string becomes its
/// string, and `undefined` given for an optional value means none.
struct WPTSubtest: Sendable {
  var name: String
  var passes: @Sendable () -> Bool

  init(_ name: String, passes: @escaping @Sendable () -> Bool) {
    self.name = name
    self.passes = passes
  }
}

/// The subtests ported from one upstream test file in `url/`, and how many
/// subtests the file has in all, ported or not.
struct WPTFile: Sendable, CustomTestStringConvertible {
  var name: String
  var upstreamTotal: Int
  var subtests: [WPTSubtest]

  var testDescription: String { name }
}

extension URLSearchParams {
  /// Whether the list is exactly `pairs`, code point by code point: what
  /// upstream checks by iterating the object.
  func listEquals(_ pairs: [[String]]) -> Bool {
    list.count == pairs.count
      && zip(list, pairs).allSatisfy { pair, expected in
        expected.count == 2
          && pair.name.unicodeScalars.elementsEqual(expected[0].unicodeScalars)
          && pair.value.unicodeScalars.elementsEqual(expected[1].unicodeScalars)
      }
  }
}

/// Whether two strings hold the same code points, unlike `==`, which treats
/// canonically equivalent strings as equal.
func same(_ actual: String?, _ expected: String?) -> Bool {
  guard let actual, let expected else { return actual == nil && expected == nil }
  return actual.unicodeScalars.elementsEqual(expected.unicodeScalars)
}
