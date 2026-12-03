/// What kind of node a ``NodeID`` names.
///
/// Attributes are not nodes in this package: see ``Attribute``.
public enum NodeKind: UInt8, Hashable, Sendable {
  case cdataSection
  case comment
  case document
  case documentFragment
  case documentType
  case element
  case processingInstruction
  case text

  /// Whether nodes of this kind hold character data: text, CDATA sections,
  /// comments, and processing instructions.
  public var isCharacterData: Bool {
    switch self {
    case .cdataSection, .comment, .processingInstruction, .text: true
    case .document, .documentFragment, .documentType, .element: false
    }
  }

  /// Whether nodes of this kind are `Text` nodes, which includes CDATA sections.
  public var isText: Bool {
    self == .text || self == .cdataSection
  }
}
