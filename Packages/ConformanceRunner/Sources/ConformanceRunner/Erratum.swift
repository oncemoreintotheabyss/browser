import Foundation

/// An upstream test that is wrong: what it expects, what is correct and why, and, where the
/// suite's format can state it, the corrected expectation the ratchet checks instead.
///
/// The evidence must be spec text, at least two shipping engines agreeing, or an upstream
/// maintainer agreeing; "our engine does X" is not enough.
public struct Erratum: Decodable, Equatable, Sendable {
  /// The case's ID, as the adapter gives it.
  public var id: String
  /// What upstream's test expects.
  public var upstreamExpects: String
  /// What is correct.
  public var correct: String
  /// Why: the spec text, the engines that agree, or the maintainer who agreed.
  public var evidence: String
  /// The upstream issue or pull request, once there is one.
  public var link: String?
  /// The case as it should read, in the suite's own format; nil when the format cannot state
  /// it, and then the case is not run.
  public var corrected: JSONValue?

  /// The corrected expectation decoded as the adapter's input, or nil when there is none.
  public func corrected<Input: Decodable>(as type: Input.Type) throws -> Input? {
    guard let corrected else { return nil }
    return try JSONDecoder().decode(type, from: JSONEncoder().encode(corrected))
  }
}
