extension LogicalProperty {
  /// Every flow-relative longhand.
  static let all: [LogicalProperty] =
    [
      .blockSize, .inlineSize, .maximumBlockSize, .maximumInlineSize, .minimumBlockSize,
      .minimumInlineSize, .overflowBlock, .overflowInline, .overscrollBehaviorBlock,
      .overscrollBehaviorInline,
    ]
    + LogicalSide.allCases.flatMap { side in
      [
        .borderColor(side), .borderStyle(side), .borderWidth(side), .inset(side), .margin(side),
        .overflowClipMargin(side), .padding(side), .scrollMargin(side), .scrollPadding(side),
      ]
    }

  /// The flow-relative longhand of this CSS name, or nil when there is none.
  init?(name: String) {
    guard let property = Self.all.first(where: { $0.name == name }) else { return nil }
    self = property
  }
}
