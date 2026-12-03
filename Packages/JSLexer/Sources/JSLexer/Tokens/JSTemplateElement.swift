/// One piece of a template literal: the text between `` ` `` or `}` and the next `${` or `` ` ``.
public struct JSTemplateElement: Sendable, Hashable {
  /// Which production the piece is.
  public var position: Position

  /// The Template Value (TV) as UTF-16 code units: escapes decoded, line terminators normalized to
  /// U+000A. `nil` when the piece contains a `NotEscapeSequence` such as `\u{` or `\01`; that is
  /// a Syntax Error in an untagged template and `undefined` in a tagged one, which the parser decides.
  public var cooked: [UInt16]?

  /// The Template Raw Value (TRV) as UTF-16 code units: the source text as written, with
  /// `<CR><LF>` and `<CR>` normalized to U+000A.
  public var raw: [UInt16]

  public init(position: Position, cooked: [UInt16]?, raw: [UInt16]) {
    self.position = position
    self.cooked = cooked
    self.raw = raw
  }

  public enum Position: Sendable, Hashable, CaseIterable {
    /// `TemplateHead`: from `` ` `` to `${`.
    case head

    /// `TemplateMiddle`: from `}` to `${`.
    case middle

    /// `NoSubstitutionTemplate`: from `` ` `` to `` ` ``.
    case noSubstitution

    /// `TemplateTail`: from `}` to `` ` ``.
    case tail

    /// Whether a substitution (`${ Expression }`) follows this piece.
    public var isFollowedBySubstitution: Bool { self == .head || self == .middle }
  }
}
