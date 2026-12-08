/// Where a ``Font``'s face comes from.
public enum FontSource: Sendable, Hashable, Codable {
  /// A face installed on the system, named by its PostScript name, for
  /// example `Helvetica-Bold`. The name is what CoreText's
  /// `CTFontCopyPostScriptName` returns and what `CTFontCreateWithName`
  /// accepts.
  case installed(postScriptName: String)

  /// A face loaded from data, such as a web font, named by an identifier
  /// the consumer resolves through a table it is given with the list.
  case loaded(identifier: FontIdentifier)

  /// The system's user interface font (San Francisco on Apple platforms),
  /// upright or italic, which has no public PostScript name: a consumer
  /// makes it with CoreText's `CTFontCreateUIFontForLanguage` and the
  /// system font type. Its weight is the `wght` axis among the font's
  /// ``Font/variations``, since the face is variable.
  case systemUI(isItalic: Bool)
}
