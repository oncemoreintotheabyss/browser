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
}
