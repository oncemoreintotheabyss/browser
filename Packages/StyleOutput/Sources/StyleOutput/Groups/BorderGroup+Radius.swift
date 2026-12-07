extension ComputedStyle {
  /// `border-bottom-left-radius`. Initial value: `0`.
  public var borderBottomLeftRadius: CornerRadius {
    get { border.value.bottomLeftRadius }
    set { border.value.bottomLeftRadius = newValue }
  }

  /// `border-bottom-right-radius`. Initial value: `0`.
  public var borderBottomRightRadius: CornerRadius {
    get { border.value.bottomRightRadius }
    set { border.value.bottomRightRadius = newValue }
  }

  /// `border-top-left-radius`. Initial value: `0`.
  public var borderTopLeftRadius: CornerRadius {
    get { border.value.topLeftRadius }
    set { border.value.topLeftRadius = newValue }
  }

  /// `border-top-right-radius`. Initial value: `0`.
  public var borderTopRightRadius: CornerRadius {
    get { border.value.topRightRadius }
    set { border.value.topRightRadius = newValue }
  }
}
