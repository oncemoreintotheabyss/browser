/// A document's stylesheets once loaded and read, with their `@import`s in place, by what the
/// document has for each: a `link` element's URL or a `style` element's text. They stay good
/// while a script moves, adds and removes the elements
/// (`DocumentStylesheets.authorStylesheets(in:document:loaded:)`).
public struct LoadedStylesheets: Sendable {
  private var sheets: [PendingStylesheet.Source: Stylesheet] = [:]

  /// None: a document's linked stylesheets and `@import`s are left out.
  public init() {}

  subscript(source: PendingStylesheet.Source) -> Stylesheet? {
    get { sheets[source] }
    set { sheets[source] = newValue }
  }
}
