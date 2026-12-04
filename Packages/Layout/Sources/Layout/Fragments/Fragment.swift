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

  /// A line box. Only a block container's fragment has these as children,
  /// and then only these.
  case line(LineFragment)

  /// A run of text on a line. Only a line or an inline box's fragment has
  /// these as children.
  case text(TextFragment)

  /// The fragment's rectangle, relative to the top-left corner of its parent
  /// fragment's rectangle. For a box it is the border box.
  public var rectangle: Rectangle {
    switch self {
    case .box(let box): box.borderBox
    case .line(let line): line.rectangle
    case .text(let text): text.rectangle
    }
  }

  /// The styled node the fragment came from, or nil when it came from an
  /// anonymous box or is a line box.
  public var node: StyledNodeID? {
    switch self {
    case .box(let box): box.node
    case .line: nil
    case .text(let text): text.node
    }
  }

  /// The fragments inside this one.
  public var children: [Fragment] {
    switch self {
    case .box(let box): box.children
    case .line(let line): line.children
    case .text: []
    }
  }
}

extension Fragment: Codable {
  private enum CodingKeys: String, CodingKey {
    case box
    case line
    case text
  }

  /// Reads an object with one key naming the case.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    guard container.allKeys.count == 1, let key = container.allKeys.first else {
      throw DecodingError.dataCorrupted(
        DecodingError.Context(
          codingPath: decoder.codingPath,
          debugDescription: "A fragment has exactly one key: box, line, or text."
        )
      )
    }
    switch key {
    case .box: self = .box(try container.decode(BoxFragment.self, forKey: .box))
    case .line: self = .line(try container.decode(LineFragment.self, forKey: .line))
    case .text: self = .text(try container.decode(TextFragment.self, forKey: .text))
    }
  }

  /// Writes an object with one key naming the case.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case .box(let box): try container.encode(box, forKey: .box)
    case .line(let line): try container.encode(line, forKey: .line)
    case .text(let text): try container.encode(text, forKey: .text)
    }
  }
}
