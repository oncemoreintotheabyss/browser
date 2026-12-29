/// The computed value of `page`, the specified value: `auto`, or the name
/// of a page type as written.
///
/// [CSS Paged Media 3](https://drafts.csswg.org/css-page-3/#using-named-pages)
enum PageName: Sendable, Hashable {
  case auto
  case named(String)
}
