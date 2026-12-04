/// The lists of element names tree construction tests against.
enum ElementNames {
  /// HTML elements in the special category
  /// (https://html.spec.whatwg.org/multipage/parsing.html#special).
  static let special: Set<String> = [
    "address", "applet", "area", "article", "aside", "base", "basefont", "bgsound",
    "blockquote", "body", "br", "button", "caption", "center", "col", "colgroup", "dd",
    "details", "dir", "div", "dl", "dt", "embed", "fieldset", "figcaption", "figure", "footer",
    "form", "frame", "frameset", "h1", "h2", "h3", "h4", "h5", "h6", "head", "header", "hgroup",
    "hr", "html", "iframe", "img", "input", "keygen", "li", "link", "listing", "main",
    "marquee", "menu", "meta", "nav", "noembed", "noframes", "noscript", "object", "ol", "p",
    "param", "plaintext", "pre", "script", "search", "section", "select", "source", "style",
    "summary", "table", "tbody", "td", "template", "textarea", "tfoot", "th", "thead", "title",
    "tr", "track", "ul", "wbr", "xmp",
  ]

  /// MathML elements in the special category.
  static let mathMLSpecial: Set<String> = ["annotation-xml", "mi", "mn", "mo", "ms", "mtext"]

  /// SVG elements in the special category. They are also the SVG HTML integration points.
  static let svgSpecial: Set<String> = ["desc", "foreignObject", "title"]

  static let mathMLTextIntegrationPoints: Set<String> = ["mi", "mn", "mo", "ms", "mtext"]

  /// The HTML elements a search for an element "in scope" stops at. The MathML and SVG
  /// ones are the special elements of those namespaces.
  static let scopeBoundaries: Set<String> = [
    "applet", "caption", "html", "marquee", "object", "select", "table", "td", "template", "th",
  ]

  /// What list item scope adds to the scope boundaries.
  static let listContainers: Set<String> = ["ol", "ul"]

  /// The boundaries of table scope, which are also what "clear the stack back to a table
  /// context" stops at.
  static let tableScopeBoundaries: Set<String> = ["html", "table", "template"]

  static let tableOrTemplate: Set<String> = ["table", "template"]

  /// The special elements a new list item looks past when it closes an open one.
  static let transparentToListItems: Set<String> = ["address", "div", "p"]

  static let headings: Set<String> = ["h1", "h2", "h3", "h4", "h5", "h6"]

  /// https://html.spec.whatwg.org/multipage/parsing.html#generate-implied-end-tags
  static let impliedEndTags: Set<String> = [
    "dd", "dt", "li", "optgroup", "option", "p", "rb", "rp", "rt", "rtc",
  ]

  /// https://html.spec.whatwg.org/multipage/parsing.html#generate-all-implied-end-tags-thoroughly
  static let thoroughlyImpliedEndTags: Set<String> = [
    "caption", "colgroup", "dd", "dt", "li", "optgroup", "option", "p", "rb", "rp", "rt", "rtc",
    "tbody", "td", "tfoot", "th", "thead", "tr",
  ]

  /// The elements that may still be open at the end of the body without a parse error.
  static let allowedOpenAtEndOfBody: Set<String> = [
    "body", "dd", "dt", "html", "li", "optgroup", "option", "p", "rb", "rp", "rt", "rtc",
    "tbody", "td", "tfoot", "th", "thead", "tr",
  ]

  static let tableSections: Set<String> = ["tbody", "tfoot", "thead"]

  /// The start tags that end a caption or a cell: the parts a table is made of.
  static let tableStructure: Set<String> = [
    "caption", "col", "colgroup", "tbody", "td", "tfoot", "th", "thead", "tr",
  ]

  /// The elements in which text is collected by the "in table text" insertion mode.
  static let tableTextParents: Set<String> = ["table", "tbody", "template", "tfoot", "thead", "tr"]

  /// The elements foster parenting applies to when one of them is the target
  /// (https://html.spec.whatwg.org/multipage/parsing.html#appropriate-place-for-inserting-a-node).
  static let fosterParentingTargets: Set<String> = ["table", "tbody", "tfoot", "thead", "tr"]
}
