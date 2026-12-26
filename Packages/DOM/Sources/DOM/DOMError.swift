/// Why an operation on a ``DOMTree`` was refused.
///
/// Each case is one of the `DOMException` names the DOM Standard throws.
public enum DOMError: Error, Hashable, Sendable {
  /// The operation would yield an incorrect node tree.
  case hierarchyRequest
  /// An offset is outside the data it is into.
  case indexSize
  /// The attribute belongs to another element.
  case inUseAttribute
  /// A string contains characters that are not allowed there.
  case invalidCharacter
  /// The node is of a kind the operation does not take.
  case invalidNodeType
  /// The objects are not in a state the operation can work on: a range that
  /// partially contains a node other than text, say.
  case invalidState
  /// A name and a namespace do not go together.
  case namespace
  /// The node named is not where the operation needs it to be.
  case notFound
  /// The operation is not supported on this kind of node or document.
  case notSupported
  /// A string does not parse: a position name, or a selector.
  case syntax

  /// The name of the `DOMException` scripts see for this error.
  public var exceptionName: String {
    switch self {
    case .hierarchyRequest: "HierarchyRequestError"
    case .indexSize: "IndexSizeError"
    case .inUseAttribute: "InUseAttributeError"
    case .invalidCharacter: "InvalidCharacterError"
    case .invalidNodeType: "InvalidNodeTypeError"
    case .invalidState: "InvalidStateError"
    case .namespace: "NamespaceError"
    case .notFound: "NotFoundError"
    case .notSupported: "NotSupportedError"
    case .syntax: "SyntaxError"
    }
  }
}
