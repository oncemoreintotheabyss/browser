/// A run of a code block's instructions, by position.
public struct InstructionRange: Hashable, Sendable {
  /// The first instruction in the range.
  public var start: UInt32
  /// The instruction just past the last one in the range.
  public var end: UInt32

  public init(start: UInt32, end: UInt32) {
    self.start = start
    self.end = end
  }

  /// Whether the instruction at `position` is in the range.
  public func contains(_ position: Int) -> Bool {
    Int(start) <= position && position < Int(end)
  }
}
