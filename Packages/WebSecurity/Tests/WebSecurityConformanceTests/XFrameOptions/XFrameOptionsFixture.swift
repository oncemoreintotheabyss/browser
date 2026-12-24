import Foundation

/// `Tests/Fixtures/x-frame-options/frames.json`: the `x-frame-options/` files' cases, each group
/// one upstream file's `xfo_simple_tests` calls and its `xfo_test` calls written out as frames.
struct XFrameOptionsFixture: Decodable {
  struct Group: Decodable {
    var file: String
    var simple: [SimpleTests]?
    var frames: [FramesCase]?

    /// Every subtest of the file, in upstream's order: the simple tests' expansions, then the
    /// frames.
    var cases: [FramesCase] {
      (simple ?? []).flatMap(\.cases) + (frames ?? [])
    }
  }

  /// One frame: same-origin or cross-origin with the top-level document, and the response's
  /// `X-Frame-Options` field lines and `Content-Security-Policy`.
  struct Frame: Decodable {
    var origin: String
    var xFrameOptions: [String]
    var redirectXFrameOptions: [String]?
    var csp: String?
  }

  /// One subtest: the frames, outermost first, and whether all of them are shown.
  struct FramesCase: Decodable {
    var name: String
    var frames: [Frame]
    var loads: Bool
  }

  /// One `xfo_simple_tests` call of `support/helper.sub.js`.
  struct SimpleTests: Decodable {
    var value: String
    var value2: String?
    var csp: String?
    var sameOriginAllowed: Bool
    var crossOriginAllowed: Bool

    /// The subtests `xfo_simple_tests` makes, named as it names them: same-origin ones, then
    /// cross-origin ones; each the value (and `value2` as a second field line), and when there
    /// are two different values, also reversed, joined by a comma, and both.
    var cases: [FramesCase] {
      [("same", "same-origin", sameOriginAllowed), ("cross", "cross-origin", crossOriginAllowed)]
        .flatMap { origin, sameOrCross, allowed in
          variants.map { label, lines in
            let verb = allowed ? "allows" : "blocks"
            let cspText = csp.map { " with CSP \($0)" } ?? ""
            return FramesCase(
              name: "`\(label)` \(verb) \(sameOrCross) framing\(cspText)",
              frames: [Frame(origin: origin, xFrameOptions: lines, csp: csp)],
              loads: allowed)
          }
        }
    }

    private var variants: [(label: String, lines: [String])] {
      let first = Self.message(value)
      guard let value2 else { return [(first, [value])] }

      let second = Self.message(value2)
      var variants = [("\(first);\(value2)", [value, value2])]
      if value2 != value {
        variants.append(("\(second);\(first)", [value2, value]))
        variants.append(("\(first),\(second)", ["\(value),\(value2)"]))
        variants.append(("\(second),\(first)", ["\(value2),\(value)"]))
      }
      return variants
    }

    private static func message(_ value: String) -> String {
      value.isEmpty ? "(the empty string)" : value
    }
  }

  var about: String
  var groups: [Group]

  static func load() throws -> XFrameOptionsFixture {
    let data = try Data(contentsOf: Suite.fixture("x-frame-options/frames.json"))
    return try JSONDecoder().decode(XFrameOptionsFixture.self, from: data)
  }
}
