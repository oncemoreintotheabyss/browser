/// A program the compiler cannot compile: a feature it does not support yet,
/// or a limit of the bytecode (65,536 registers per frame).
///
/// The parser has already reported every early error, so this is a
/// SyntaxError the specification defines only for direct eval code, whose
/// errors depend on the scope it is evaluated in (`isSyntaxError`); an
/// embedder reports any other as one anyway, since the script cannot run.
public struct JSCompileError: Error, Hashable, Sendable {
  public var message: String
  /// The UTF-8 offset of the construct.
  public var offset: Int
  /// Whether the specification makes this a SyntaxError: direct eval code
  /// that declares a name its scope forbids (EvalDeclarationInstantiation).
  public var isSyntaxError: Bool

  public init(message: String, offset: Int, isSyntaxError: Bool = false) {
    self.message = message
    self.offset = offset
    self.isSyntaxError = isSyntaxError
  }
}
