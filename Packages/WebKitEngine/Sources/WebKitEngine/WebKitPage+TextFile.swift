extension WebKitPage {
  /// The space around a text file's text, in points: at the sides and the
  /// bottom, and at the top when the title bar needs less.
  private static let textFileMargin = 16.0

  /// Starts a text file's text below the title bar, and keeps it off the
  /// sides. Does nothing to any other document.
  ///
  /// The space is padding inside what scrolls, so the text still scrolls
  /// all the way up, under the title bar. It is divided by the document's
  /// zoom, which would otherwise make it larger.
  func placeTextFile() {
    let spaces = ["top": max(topInset, Self.textFileMargin), "margin": Self.textFileMargin]
    Task { [weak self] in _ = await self?.callScript(Self.textFileScript, spaces) }
  }

  /// Takes `top` and `margin`. WebKit shows a text file as a document of its
  /// own making, of the file's type, whose body is one `pre`.
  private static let textFileScript = """
    const type = document.contentType;
    const isText = /^text\\/(?!html$|xml$|xsl$)/.test(type)
      || /[\\/+](json|javascript|ecmascript|x-javascript)$/.test(type);
    const text = document.body?.querySelector(":scope > pre");
    if (!isText || !text) { return; }
    const zoom = parseFloat(document.documentElement.style.zoom) || 1;
    document.body.style.margin = "0";
    document.body.style.padding = `${top / zoom}px ${margin / zoom}px ${margin / zoom}px`;
    text.style.margin = "0";
    """
}
