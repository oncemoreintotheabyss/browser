/// The index of a node in `JSSyntaxTree.nodes`.
public struct JSNodeID: Sendable, Hashable {
  /// The position of the node in `JSSyntaxTree.nodes`.
  public let index: UInt32

  /// Creates the identifier of the node at `index`.
  public init(index: UInt32) {
    self.index = index
  }
}

/// A run of child nodes: a slice of `JSSyntaxTree.listItems`.
public struct JSNodeList: Sendable, Hashable {
  /// The position of the first child in `JSSyntaxTree.listItems`.
  public let start: UInt32

  /// How many children there are.
  public let count: UInt32

  /// The list with no children.
  public static let empty = JSNodeList(start: 0, count: 0)

  /// Creates the list of `count` children starting at `start`.
  public init(start: UInt32, count: UInt32) {
    self.start = start
    self.count = count
  }

  /// Whether there are no children.
  public var isEmpty: Bool { count == 0 }
}

/// The index of an interned identifier name in `JSSyntaxTree.names`.
///
/// Two identifiers with the same StringValue have the same `JSNameID`.
public struct JSNameID: Sendable, Hashable {
  /// The position of the name in `JSSyntaxTree.names`.
  public let index: UInt32

  /// Creates the identifier of the name at `index`.
  public init(index: UInt32) {
    self.index = index
  }
}

/// The index of a string value in `JSSyntaxTree.strings`.
public struct JSStringID: Sendable, Hashable {
  /// The position of the string in `JSSyntaxTree.strings`.
  public let index: UInt32

  /// Creates the identifier of the string at `index`.
  public init(index: UInt32) {
    self.index = index
  }
}

/// The source text a node was parsed from, as UTF-8 offsets.
public struct JSSourceRange: Sendable, Hashable {
  /// The offset of the node's first byte.
  public let start: UInt32

  /// The offset just past the node's last byte.
  public let end: UInt32

  /// Creates the range from `start` up to, not including, `end`.
  public init(start: UInt32, end: UInt32) {
    self.start = start
    self.end = end
  }
}
