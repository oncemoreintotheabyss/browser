extension HTMLTreeBuilder {
  /// Creates a builder that parses `text`, the whole of a text file, already decoded, into a
  /// document whose body is one `pre` element holding the text: the page load processing
  /// model for text files
  /// (https://html.spec.whatwg.org/multipage/document-lifecycle.html#read-text).
  ///
  /// The builder acts as if the tokenizer had emitted a `pre` start tag and a line feed, then
  /// tokenizes `text` in the PLAINTEXT state, so nothing in it is markup. The `pre` start tag
  /// has no source position of its own; it is located at the start of the text.
  public init(plainText text: String) {
    self.init(text)
    processTokenizerToken(.startTag(name: "pre", attributes: [], isSelfClosing: false))
    processTokenizerToken(.character("\n"))
    tokenizer.switchState(to: .plaintext)
  }
}
