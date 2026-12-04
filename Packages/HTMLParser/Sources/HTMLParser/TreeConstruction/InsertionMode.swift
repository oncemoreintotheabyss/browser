/// The insertion modes of tree construction
/// (https://html.spec.whatwg.org/multipage/parsing.html#the-insertion-mode).
enum InsertionMode: Equatable, Sendable {
  case afterAfterBody
  case afterBody
  case afterHead
  case beforeHTML
  case beforeHead
  case inBody
  case inHead
  case inHeadNoscript
  case initial
  case text
}
