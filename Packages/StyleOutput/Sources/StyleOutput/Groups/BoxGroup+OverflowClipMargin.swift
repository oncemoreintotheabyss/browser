extension ComputedStyle {
  /// `overflow-clip-margin-bottom`. Initial value: `0px`, the padding edge.
  public var overflowClipMarginBottom: OverflowClipMargin {
    get { box.value.overflowClipMarginBottom }
    set { box.value.overflowClipMarginBottom = newValue }
  }

  /// `overflow-clip-margin-left`. Initial value: `0px`, the padding edge.
  public var overflowClipMarginLeft: OverflowClipMargin {
    get { box.value.overflowClipMarginLeft }
    set { box.value.overflowClipMarginLeft = newValue }
  }

  /// `overflow-clip-margin-right`. Initial value: `0px`, the padding edge.
  public var overflowClipMarginRight: OverflowClipMargin {
    get { box.value.overflowClipMarginRight }
    set { box.value.overflowClipMarginRight = newValue }
  }

  /// `overflow-clip-margin-top`. Initial value: `0px`, the padding edge.
  public var overflowClipMarginTop: OverflowClipMargin {
    get { box.value.overflowClipMarginTop }
    set { box.value.overflowClipMarginTop = newValue }
  }
}
