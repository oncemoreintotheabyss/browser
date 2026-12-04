import DisplayList
import StyleOutput

/// One node of the layout tree: a positioned rectangle that came out of
/// laying out a box.
///
/// In JSON a fragment is an object with one key, the case name, whose value
/// is that case's fragment: `{ "box": { … } }`.
public enum Fragment: Sendable, Hashable {
  /// A box, or one piece of a box that was broken.
  case box(BoxFragment)

  /// The fragment's rectangle, relative to the top-left corner of its parent
  /// fragment's rectangle. For a box it is the border box.
  public var rectangle: Rectangle {
    switch self {
    case .box(let box): box.borderBox
    }
  }

  /// The styled node the fragment came from, or nil when it came from an
  /// anonymous box.
  public var node: StyledNodeID? {
    switch self {
    case .box(let box): box.node
    }
  }

  /// The fragments inside this one.
  public var children: [Fragment] {
    switch self {
    case .box(let box): box.children
    }
  }
}

extension Fragment: Codable {
  private enum CodingKeys: String, CodingKey {
    case box
  }

  /// Reads an object with one key naming the case.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self = .box(try container.decode(BoxFragment.self, forKey: .box))
  }

  /// Writes an object with one key naming the case.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case .box(let box): try container.encode(box, forKey: .box)
    }
  }
}
