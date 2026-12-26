/// How an article looks. `decisions/how-an-article-looks.md` says who decided what.
enum ReaderStyle {
  static func css(font: ReaderFont) -> String {
    """

    :root {
      color-scheme: light dark;
      background: Canvas;
      color: CanvasText;
      font: 20px/1.6 \(font.family);
      -webkit-text-size-adjust: 100%;
    }
    body { margin: 0; padding: 3em 1em 5em; overflow-wrap: break-word; }
    article { max-width: 34em; margin: 0 auto; }
    h1, h2, h3, h4, h5, h6 { line-height: 1.25; margin: 1.6em 0 0.6em; }
    h1 { font-size: 1.9em; margin-top: 0; }
    h2 { font-size: 1.4em; }
    h3 { font-size: 1.2em; }
    h4, h5, h6 { font-size: 1em; }
    a { color: LinkText; }
    .details, figcaption, caption {
      color: #6e6e73;
      color: light-dark(#6e6e73, #98989d);
      font-size: 0.8em;
    }
    .details { margin: 0 0 2.5em; }
    .player { display: block; margin: 1em 0; }
    figure { margin: 1.5em 0; }
    img, svg, video { max-width: 100%; height: auto; }
    audio { width: 100%; }
    blockquote { margin: 1.5em 0; padding: 0 1em; border-inline-start: 3px solid #8e8e93; }
    code, kbd, pre, samp { font-family: ui-monospace, Menlo, monospace; font-size: 0.85em; }
    pre { white-space: pre-wrap; overflow-wrap: anywhere; }
    pre code { font-size: inherit; }
    .table { overflow-x: auto; margin: 1.5em 0; }
    table { border-collapse: collapse; font-size: 0.85em; }
    td, th { padding: 0.4em 0.8em; border: 1px solid #8e8e93; vertical-align: top; }
    hr { border: 0; border-top: 1px solid #8e8e93; margin: 2em 0; }

    """
  }
}
