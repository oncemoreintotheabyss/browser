/// The text of a script and where it came from.
public struct ScriptSource: Equatable, Sendable {
  /// The script's source text.
  public var text: String

  /// The URL the script is known by in errors: the script's own URL for an external script,
  /// the document's for an inline one.
  public var url: String

  /// The 1-based line of `url` that the text starts on: 1 for an external script, the line
  /// of the `script` start tag for an inline one.
  public var startLine: Int

  public init(text: String, url: String, startLine: Int = 1) {
    self.text = text
    self.url = url
    self.startLine = startLine
  }
}
