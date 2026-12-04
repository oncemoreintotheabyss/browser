/// A program the compiler cannot compile: a feature it does not support yet,
/// or a limit of the bytecode (65,536 registers per frame).
///
/// The parser has already reported every early error, so this is never a
/// SyntaxError the specification defines; an embedder reports it as one
/// anyway, since the script cannot run.
public struct JSCompileError: Error, Hashable, Sendable {
  public var message: String
  /// The UTF-8 offset of the construct.
  public var offset: Int

  public init(message: String, offset: Int) {
    self.message = message
    self.offset = offset
  }
}
