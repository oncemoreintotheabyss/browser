import StyleOutput

/// A longhand property a declaration can set.
///
/// The cascade runs over these. Most are the physical longhands of
/// `StyleOutput`; the flow-relative ones are mapped onto those once the
/// element's `writing-mode` and `direction` are known; `content` is read
/// by Style itself to generate `::before` and `::after`, and so is
/// `color-scheme` for the colors that depend on it; custom properties
/// carry their names; and the uncarried ones are parsed and cascaded with
/// nowhere in `StyleOutput` to go yet.
public enum PropertyID: Sendable, Hashable {
  case colorScheme
  case content
  case custom(String)
  case logical(LogicalProperty)
  case physical(StyleProperty)
  case uncarried(UncarriedProperty)

  /// The property's CSS name.
  public var name: String {
    switch self {
    case .colorScheme: "color-scheme"
    case .content: "content"
    case .custom(let name): name
    case .logical(let property): property.name
    case .physical(let property): property.rawValue
    case .uncarried(let property): property.name
    }
  }

  /// Whether the property inherits when nothing sets it. Custom properties
  /// do (CSS Variables 1, section 2: "Inherited: yes"), and so does
  /// `color-scheme`; `content` does not.
  var isInherited: Bool {
    switch self {
    case .colorScheme: true
    case .content: false
    case .custom: true
    case .logical: false
    case .physical(let property): property.isInherited
    case .uncarried(let property): property.isInherited
    }
  }
}

/// A side of the box named relative to the flow of text: CSS Writing
/// Modes 4, section 6.2.
public enum LogicalSide: String, Sendable, Hashable, CaseIterable {
  case blockEnd = "block-end"
  case blockStart = "block-start"
  case inlineEnd = "inline-end"
  case inlineStart = "inline-start"
}

/// A flow-relative longhand of CSS Logical Properties 1: one that names a
/// side or axis by the flow of text instead of physically.
public enum LogicalProperty: Sendable, Hashable {
  case blockSize
  case borderColor(LogicalSide)
  case borderStyle(LogicalSide)
  case borderWidth(LogicalSide)
  case inlineSize
  case inset(LogicalSide)
  case margin(LogicalSide)
  case maximumBlockSize
  case maximumInlineSize
  case minimumBlockSize
  case minimumInlineSize
  case overflowBlock
  case overflowInline
  case overscrollBehaviorBlock
  case overscrollBehaviorInline
  case padding(LogicalSide)
  case overflowClipMargin(LogicalSide)
  case scrollMargin(LogicalSide)
  case scrollPadding(LogicalSide)

  /// The property's CSS name.
  public var name: String {
    switch self {
    case .blockSize: "block-size"
    case .borderColor(let side): "border-\(side.rawValue)-color"
    case .borderStyle(let side): "border-\(side.rawValue)-style"
    case .borderWidth(let side): "border-\(side.rawValue)-width"
    case .inlineSize: "inline-size"
    case .inset(let side): "inset-\(side.rawValue)"
    case .margin(let side): "margin-\(side.rawValue)"
    case .maximumBlockSize: "max-block-size"
    case .maximumInlineSize: "max-inline-size"
    case .minimumBlockSize: "min-block-size"
    case .minimumInlineSize: "min-inline-size"
    case .overflowBlock: "overflow-block"
    case .overflowInline: "overflow-inline"
    case .overscrollBehaviorBlock: "overscroll-behavior-block"
    case .overscrollBehaviorInline: "overscroll-behavior-inline"
    case .padding(let side): "padding-\(side.rawValue)"
    case .overflowClipMargin(let side): "overflow-clip-margin-\(side.rawValue)"
    case .scrollMargin(let side): "scroll-margin-\(side.rawValue)"
    case .scrollPadding(let side): "scroll-padding-\(side.rawValue)"
    }
  }
}
