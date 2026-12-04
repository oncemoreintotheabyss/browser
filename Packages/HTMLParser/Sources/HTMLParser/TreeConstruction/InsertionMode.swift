/// The insertion modes of tree construction
/// (https://html.spec.whatwg.org/multipage/parsing.html#the-insertion-mode).
enum InsertionMode: Equatable, Sendable {
  case afterAfterBody
  case afterAfterFrameset
  case afterBody
  case afterFrameset
  case afterHead
  case beforeHTML
  case beforeHead
  case inBody
  case inCaption
  case inCell
  case inColumnGroup
  case inFrameset
  case inHead
  case inHeadNoscript
  case inRow
  case inTable
  case inTableBody
  case inTableText
  case inTemplate
  case initial
  case text
}
