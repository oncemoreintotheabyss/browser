/// An `other_extensions` of UTS 35: a singleton other than `u`, `t`, and
/// `x`, and one or more subtags of two to eight letters and digits.
public struct OtherExtension: Hashable, Sendable {
  public var singleton: Character
  public var subtags: [String]

  public init(singleton: Character, subtags: [String]) {
    self.singleton = singleton
    self.subtags = subtags
  }
}
