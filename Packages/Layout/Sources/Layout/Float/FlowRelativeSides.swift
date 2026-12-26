import StyleOutput

/// `float` and `clear`'s `inline-start` and `inline-end` name sides of the containing block's
/// inline axis
/// ([CSS Logical Properties 1, section 2.1](https://drafts.csswg.org/css-logical-1/#float-clear)):
/// left and right when its `direction` is `ltr`, right and left when it is `rtl`. Style keeps
/// them as computed values; layout makes them physical here, against the containing block.
extension FloatSide {
  /// The physical side: `left`, `right`, or `none`.
  func physical(in direction: Direction) -> FloatSide {
    switch (self, direction) {
    case (.inlineStart, .leftToRight), (.inlineEnd, .rightToLeft): .left
    case (.inlineStart, .rightToLeft), (.inlineEnd, .leftToRight): .right
    default: self
    }
  }
}

extension Clear {
  /// The physical sides: `left`, `right`, `both`, or `none`.
  func physical(in direction: Direction) -> Clear {
    switch (self, direction) {
    case (.inlineStart, .leftToRight), (.inlineEnd, .rightToLeft): .left
    case (.inlineStart, .rightToLeft), (.inlineEnd, .leftToRight): .right
    default: self
    }
  }
}
