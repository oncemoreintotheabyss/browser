extension Stylesheet {
  /// The user-agent stylesheet for HTML documents.
  public static let userAgentHTML = Stylesheet(
    parsing: UserAgentStylesheet.text, origin: .userAgent)
}

/// The rules of the HTML Standard's "Rendering" section (section 15,
/// https://html.spec.whatwg.org/multipage/rendering.html, read December
/// 2026) that use properties Style supports, in the section's order.
///
/// Left out: declarations of properties Style does not parse (they would
/// be dropped anyway, but leaving them out keeps this readable), rules for
/// replaced elements and form control internals, and the quirks mode
/// rules. The standard now writes headings as `:heading` and
/// `:heading(n)`, which `Selectors` does not support; the rules here use
/// `h1` to `h6`, which is what those selectors match without
/// `headingoffset`. Rules the section gives "as presentational hints" are
/// included in this stylesheet instead of a presentational hint origin.
enum UserAgentStylesheet {
  static let text = """
    @namespace "http://www.w3.org/1999/xhtml";

    /* 15.3.1 Hidden elements */
    area, base, basefont, datalist, head, link, meta, noembed,
    noframes, param, rp, script, style, template, title {
      display: none;
    }
    [hidden]:not([hidden=until-found i]):not(embed) { display: none; }
    embed[hidden] { display: inline; height: 0; width: 0; }
    input[type=hidden i] { display: none !important; }
    @media (scripting) {
      noscript { display: none !important; }
    }

    /* 15.3.2 The page: "a default value of 8px is expected to be used" for
       the body's margins. */
    html, body { display: block; }
    body { margin: 8px; }

    /* 15.3.3 Flow content */
    address, blockquote, center, dialog, div, figure, figcaption, footer, form,
    header, hr, legend, listing, main, p, plaintext, pre, search, xmp {
      display: block;
    }
    blockquote, figure, listing, p, plaintext, pre, xmp {
      margin-block: 1em;
    }
    blockquote, figure { margin-inline: 40px; }
    address { font-style: italic; }
    listing, plaintext, pre, xmp {
      font-family: monospace; white-space: pre;
    }
    dialog:not([open]) { display: none; }
    dialog {
      position: absolute;
      inset-inline-start: 0; inset-inline-end: 0;
      width: fit-content;
      height: fit-content;
      margin: auto;
      border: solid;
      padding: 1em;
      background-color: Canvas;
      color: CanvasText;
    }
    dialog:modal {
      position: fixed;
      overflow: auto;
      inset-block: 0;
      max-width: calc(100% - 6px - 2em);
      max-height: calc(100% - 6px - 2em);
    }
    [popover]:not(:popover-open):not(dialog[open]) {
      display: none;
    }
    dialog:popover-open {
      display: block;
    }
    [popover] {
      position: fixed;
      inset: 0;
      width: fit-content;
      height: fit-content;
      margin: auto;
      border: solid;
      padding: 0.25em;
      overflow: auto;
      color: CanvasText;
      background-color: Canvas;
    }
    slot {
      display: contents;
    }
    pre[wrap] { white-space: pre-wrap; }
    center, div[align=center i], div[align=middle i] { text-align: center; }
    div[align=left i] { text-align: left; }
    div[align=right i] { text-align: right; }
    div[align=justify i] { text-align: justify; }

    /* 15.3.4 Phrasing content */
    cite, dfn, em, i, var { font-style: italic; }
    b, strong { font-weight: bolder; }
    code, kbd, samp, tt { font-family: monospace; }
    big { font-size: larger; }
    small { font-size: smaller; }
    sub { vertical-align: sub; }
    sup { vertical-align: super; }
    sub, sup { line-height: normal; font-size: smaller; }
    :link { color: LinkText; }
    :visited { color: VisitedText; }
    :link, :visited { text-decoration: underline; }
    :any-link:active { color: ActiveText; }
    abbr[title], acronym[title] { text-decoration: dotted underline; }
    ins, u { text-decoration: underline; }
    del, s, strike { text-decoration: line-through; }
    mark { background: yellow; color: black; }
    q::before { content: open-quote; }
    q::after { content: close-quote; }
    nobr { white-space: nowrap; }
    nobr wbr { white-space: normal; }
    br[clear=left i] { clear: left; }
    br[clear=right i] { clear: right; }
    br[clear=all i], br[clear=both i] { clear: both; }

    /* 15.3.5 Bidirectional text */
    [dir]:dir(ltr), bdi:dir(ltr), input[type=tel i]:dir(ltr) { direction: ltr; }
    [dir]:dir(rtl), bdi:dir(rtl) { direction: rtl; }

    /* 15.3.6 Sections and headings */
    article, aside, h1, h2, h3, h4, h5, h6, hgroup, nav, section {
      display: block;
    }
    h1, h2, h3, h4, h5, h6 { font-weight: bold; }
    h1 { margin-block: 0.67em; font-size: 2.00em; }
    h2 { margin-block: 0.83em; font-size: 1.50em; }
    h3 { margin-block: 1.00em; font-size: 1.17em; }
    h4 { margin-block: 1.33em; font-size: 1.00em; }
    h5 { margin-block: 1.67em; font-size: 0.83em; }
    h6 { margin-block: 2.33em; font-size: 0.67em; }

    /* 15.3.7 Lists */
    dir, dd, dl, dt, menu, ol, ul { display: block; }
    li { display: list-item; text-align: match-parent; }
    dir, dl, menu, ol, ul { margin-block: 1em; }
    :is(dir, dl, menu, ol, ul) :is(dir, dl, menu, ol, ul) {
      margin-block: 0;
    }
    dd { margin-inline-start: 40px; }
    dir, menu, ol, ul { padding-inline-start: 40px; }
    ol, ul, menu { counter-reset: list-item; }
    ol { list-style-type: decimal; }
    dir, menu, ul { list-style-type: disc; }
    :is(dir, menu, ol, ul) :is(dir, menu, ul) { list-style-type: circle; }
    :is(dir, menu, ol, ul) :is(dir, menu, ol, ul) :is(dir, menu, ul) {
      list-style-type: square;
    }
    /* The presentational hints of the type attribute. */
    ol[type="1"], li[type="1"] { list-style-type: decimal; }
    ol[type=a s], li[type=a s] { list-style-type: lower-alpha; }
    ol[type=A s], li[type=A s] { list-style-type: upper-alpha; }
    ol[type=i s], li[type=i s] { list-style-type: lower-roman; }
    ol[type=I s], li[type=I s] { list-style-type: upper-roman; }
    ul[type=none i], li[type=none i] { list-style-type: none; }
    ul[type=disc i], li[type=disc i] { list-style-type: disc; }
    ul[type=circle i], li[type=circle i] { list-style-type: circle; }
    ul[type=square i], li[type=square i] { list-style-type: square; }
    /* CSS Lists 3, section 3.1: a marker's white space is kept. */
    ::marker { white-space: pre; }

    /* 15.3.8 Tables */
    table { display: table; }
    caption { display: table-caption; }
    colgroup, colgroup[hidden] { display: table-column-group; }
    col, col[hidden] { display: table-column; }
    thead, thead[hidden] { display: table-header-group; }
    tbody, tbody[hidden] { display: table-row-group; }
    tfoot, tfoot[hidden] { display: table-footer-group; }
    tr, tr[hidden] { display: table-row; }
    td, th { display: table-cell; }
    colgroup[hidden], col[hidden], thead[hidden], tbody[hidden],
    tfoot[hidden], tr[hidden] {
      visibility: collapse;
    }
    table { box-sizing: border-box; }
    td, th { padding: 1px; }
    th { font-weight: bold; }
    caption { text-align: center; }
    thead, tbody, tfoot, table > tr { vertical-align: middle; }
    tr, td, th { vertical-align: inherit; }
    thead, tbody, tfoot, tr { border-color: inherit; }

    /* 15.3.10 Form controls */
    input, button, textarea { line-height: initial; }
    input, select, textarea { text-align: initial; }
    input:is([type=reset i], [type=button i], [type=submit i]), button {
      text-align: center;
    }
    input, button { display: inline-block; }
    input:is([type=radio i], [type=checkbox i], [type=reset i], [type=button i],
    [type=submit i], [type=color i], [type=search i]), select, button {
      box-sizing: border-box;
    }
    textarea { white-space: pre-wrap; }

    /* 15.3.11 The hr element */
    hr {
      color: gray;
      border-style: inset;
      border-width: 1px;
      margin-block: 0.5em;
      margin-inline: auto;
      overflow: hidden;
    }

    /* 15.3.12 The fieldset and legend elements */
    fieldset {
      display: block;
      margin-inline: 2px;
      border: groove 2px ThreeDFace;
      padding-block: 0.35em 0.625em;
      padding-inline: 0.75em;
      min-inline-size: min-content;
    }
    legend { padding-inline: 2px; }

    /* 15.4.1 Embedded content */
    iframe { border: 2px inset; }

    /* 15.5.5 The details and summary elements */
    details, summary { display: block; }
    details > summary:first-of-type {
      display: list-item;
      counter-increment: list-item 0;
      list-style: disclosure-closed inside;
    }
    details[open] > summary:first-of-type { list-style-type: disclosure-open; }

    /* 15.5.13 to 15.5.17: marquee, and the widgets the prose says "render
       as an 'inline-block' box". */
    marquee { display: inline-block; text-align: initial; overflow: hidden !important; }
    meter, progress, select, textarea { display: inline-block; }
    option { display: block; }
    optgroup { display: block; font-weight: bolder; }
    """
}
