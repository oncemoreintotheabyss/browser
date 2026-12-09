/// The JavaScript behind find in page in a WebKit page, run with
/// `callJavaScript` in the `defaultClient` content world, out of the page's
/// scripts' reach. Matches are DOM ranges in text nodes outside `script`,
/// `style`, and `noscript`, found ignoring case and painted with the CSS
/// Custom Highlight API, so the document's own nodes are not changed.
enum WebKitFindScript {
  /// The name of the highlights and of the style element that colors them.
  static let name = "io-github-oncemoreintotheabyss-find"

  /// Takes `text`; highlights every match and returns how many there are.
  static let highlightAll = """
    \(findRanges)
    const ranges = findRanges(text);
    \(addStyle)
    CSS.highlights.set(name, new Highlight(...ranges));
    CSS.highlights.delete(name + "-current");
    return ranges.length;
    """

  /// Takes `text` and `index`; marks that match current and scrolls to it.
  static let showMatch = """
    \(findRanges)
    const range = findRanges(text)[index];
    if (!range) { return false; }
    CSS.highlights.set(name + "-current", new Highlight(range));
    range.startContainer.parentElement?.scrollIntoView({ block: "center" });
    return true;
    """

  /// Removes the highlights.
  static let clear = """
    const name = "\(name)";
    CSS.highlights.delete(name);
    CSS.highlights.delete(name + "-current");
    """

  private static let findRanges = """
    const name = "\(name)";
    function findRanges(text) {
      const needle = text.toLowerCase();
      const ranges = [];
      if (!needle) { return ranges; }
      const skipped = new Set(["script", "style", "noscript"]);
      const walker = document.createTreeWalker(document.body ?? document.documentElement,
        NodeFilter.SHOW_TEXT, { acceptNode(node) {
          const parent = node.parentElement;
          return parent && !skipped.has(parent.localName)
            ? NodeFilter.FILTER_ACCEPT : NodeFilter.FILTER_REJECT;
        } });
      for (let node = walker.nextNode(); node; node = walker.nextNode()) {
        const haystack = node.data.toLowerCase();
        for (let at = haystack.indexOf(needle); at !== -1;
          at = haystack.indexOf(needle, at + needle.length)) {
          const range = new Range();
          range.setStart(node, at);
          range.setEnd(node, at + needle.length);
          ranges.push(range);
        }
      }
      return ranges;
    }
    """

  private static let addStyle = """
    if (!document.getElementById(name)) {
      const style = document.createElement("style");
      style.id = name;
      style.textContent = `::highlight(${name}) { background-color: rgb(255 230 0 / 0.5); }
        ::highlight(${name}-current) { background-color: rgb(255 150 0); }`;
      (document.head ?? document.documentElement).append(style);
    }
    """
}
