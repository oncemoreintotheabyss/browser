import StyleOutput

/// The four physical sides of a box.
enum PhysicalSide: CaseIterable {
  case top
  case right
  case bottom
  case left

  var borderColor: StyleProperty {
    switch self {
    case .bottom: .borderBottomColor
    case .left: .borderLeftColor
    case .right: .borderRightColor
    case .top: .borderTopColor
    }
  }

  var borderStyle: StyleProperty {
    switch self {
    case .bottom: .borderBottomStyle
    case .left: .borderLeftStyle
    case .right: .borderRightStyle
    case .top: .borderTopStyle
    }
  }

  var borderWidth: StyleProperty {
    switch self {
    case .bottom: .borderBottomWidth
    case .left: .borderLeftWidth
    case .right: .borderRightWidth
    case .top: .borderTopWidth
    }
  }

  var inset: StyleProperty {
    switch self {
    case .bottom: .bottom
    case .left: .left
    case .right: .right
    case .top: .top
    }
  }

  var margin: StyleProperty {
    switch self {
    case .bottom: .marginBottom
    case .left: .marginLeft
    case .right: .marginRight
    case .top: .marginTop
    }
  }

  var overflowClipMargin: StyleProperty {
    switch self {
    case .bottom: .overflowClipMarginBottom
    case .left: .overflowClipMarginLeft
    case .right: .overflowClipMarginRight
    case .top: .overflowClipMarginTop
    }
  }

  var padding: StyleProperty {
    switch self {
    case .bottom: .paddingBottom
    case .left: .paddingLeft
    case .right: .paddingRight
    case .top: .paddingTop
    }
  }

  var scrollMargin: StyleProperty {
    switch self {
    case .bottom: .scrollMarginBottom
    case .left: .scrollMarginLeft
    case .right: .scrollMarginRight
    case .top: .scrollMarginTop
    }
  }

  var scrollPadding: StyleProperty {
    switch self {
    case .bottom: .scrollPaddingBottom
    case .left: .scrollPaddingLeft
    case .right: .scrollPaddingRight
    case .top: .scrollPaddingTop
    }
  }
}

extension LogicalSide {
  /// The physical side this side is for an element with this writing mode
  /// and direction: the table of CSS Writing Modes 4, section 6.4.
  func physical(writingMode: WritingMode, direction: Direction) -> PhysicalSide {
    let isLeftToRight = direction == .leftToRight
    switch (self, writingMode) {
    case (.blockStart, .horizontalTopToBottom): return .top
    case (.blockEnd, .horizontalTopToBottom): return .bottom
    case (.inlineStart, .horizontalTopToBottom): return isLeftToRight ? .left : .right
    case (.inlineEnd, .horizontalTopToBottom): return isLeftToRight ? .right : .left
    case (.blockStart, .verticalRightToLeft), (.blockStart, .sidewaysRightToLeft): return .right
    case (.blockEnd, .verticalRightToLeft), (.blockEnd, .sidewaysRightToLeft): return .left
    case (.blockStart, .verticalLeftToRight), (.blockStart, .sidewaysLeftToRight): return .left
    case (.blockEnd, .verticalLeftToRight), (.blockEnd, .sidewaysLeftToRight): return .right
    case (.inlineStart, .sidewaysLeftToRight): return isLeftToRight ? .bottom : .top
    case (.inlineEnd, .sidewaysLeftToRight): return isLeftToRight ? .top : .bottom
    case (.inlineStart, _): return isLeftToRight ? .top : .bottom
    case (.inlineEnd, _): return isLeftToRight ? .bottom : .top
    }
  }
}

extension LogicalProperty {
  /// The physical longhand this property sets on an element with this
  /// writing mode and direction (CSS Logical Properties 1, section 4).
  func physical(writingMode: WritingMode, direction: Direction) -> StyleProperty {
    let isHorizontal = writingMode == .horizontalTopToBottom
    func side(_ logical: LogicalSide) -> PhysicalSide {
      logical.physical(writingMode: writingMode, direction: direction)
    }
    switch self {
    case .blockSize: return isHorizontal ? .height : .width
    case .inlineSize: return isHorizontal ? .width : .height
    case .maximumBlockSize: return isHorizontal ? .maxHeight : .maxWidth
    case .maximumInlineSize: return isHorizontal ? .maxWidth : .maxHeight
    case .minimumBlockSize: return isHorizontal ? .minHeight : .minWidth
    case .minimumInlineSize: return isHorizontal ? .minWidth : .minHeight
    case .overflowBlock: return isHorizontal ? .overflowY : .overflowX
    case .overflowInline: return isHorizontal ? .overflowX : .overflowY
    case .overscrollBehaviorBlock: return isHorizontal ? .overscrollBehaviorY : .overscrollBehaviorX
    case .overscrollBehaviorInline:
      return isHorizontal ? .overscrollBehaviorX : .overscrollBehaviorY
    case .borderColor(let logical): return side(logical).borderColor
    case .borderStyle(let logical): return side(logical).borderStyle
    case .borderWidth(let logical): return side(logical).borderWidth
    case .inset(let logical): return side(logical).inset
    case .margin(let logical): return side(logical).margin
    case .overflowClipMargin(let logical): return side(logical).overflowClipMargin
    case .padding(let logical): return side(logical).padding
    case .scrollMargin(let logical): return side(logical).scrollMargin
    case .scrollPadding(let logical): return side(logical).scrollPadding
    }
  }
}
