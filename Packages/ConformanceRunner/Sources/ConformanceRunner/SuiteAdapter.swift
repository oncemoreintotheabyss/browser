/// One case an adapter found: a stable ID, which an expected-failure list names on one line,
/// what the package needs to run it, and its standing when it differs from the row's spec.
public struct TestCase<Input> {
  public var id: String
  public var input: Input
  public var standing: CaseStanding?

  public init(id: String, input: Input, standing: CaseStanding? = nil) {
    self.id = id
    self.input = input
    self.standing = standing
  }
}

/// Turns one suite format into cases. The cases it finds are the row's whole upstream total, so
/// a case cannot be forgotten or counted twice: a case the package cannot run yet is still
/// found, and its run ends in a skip with a reason.
public protocol SuiteAdapter {
  associatedtype Input

  /// Every case, in the suite's order. Throws when the upstream file is missing or unreadable;
  /// the ratchet reports that as an error.
  func cases() throws -> [TestCase<Input>]

  /// The case as an erratum corrects it, or nil when this format cannot state a correction.
  /// The default is nil.
  func corrected(_ testCase: TestCase<Input>, by erratum: Erratum) throws -> TestCase<Input>?
}

extension SuiteAdapter {
  public func corrected(_ testCase: TestCase<Input>, by erratum: Erratum) throws -> TestCase<
    Input
  >? {
    nil
  }
}

/// Case IDs, which an expected-failure list holds one per line.
public enum CaseID {
  /// The parts joined with ` | `, with everything outside printable ASCII, and the backslash,
  /// written as a `\u{...}` escape, so the ID fits on one line.
  public static func oneLine(_ parts: String...) -> String {
    var id = ""
    for scalar in parts.joined(separator: " | ").unicodeScalars {
      if (0x20...0x7E).contains(scalar.value), scalar != "\\" {
        id.unicodeScalars.append(scalar)
      } else {
        id += "\\u{\(String(scalar.value, radix: 16, uppercase: true))}"
      }
    }
    return id
  }
}
