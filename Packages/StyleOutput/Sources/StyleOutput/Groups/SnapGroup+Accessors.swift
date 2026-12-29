extension ComputedStyle {
  /// `scroll-initial-target` (CSS Scroll Snap 2). Initial value: `none`.
  public var scrollInitialTarget: ScrollInitialTarget {
    get { snap.value.scrollInitialTarget }
    set { snap.value.scrollInitialTarget = newValue }
  }

  /// `scroll-margin-bottom` in pixels, an outset of the box's snap area
  /// (CSS Scroll Snap 1). Initial value: 0.
  public var scrollMarginBottom: Double {
    get { snap.value.scrollMarginBottom }
    set { snap.value.scrollMarginBottom = newValue }
  }

  /// `scroll-margin-left` in pixels. Initial value: 0.
  public var scrollMarginLeft: Double {
    get { snap.value.scrollMarginLeft }
    set { snap.value.scrollMarginLeft = newValue }
  }

  /// `scroll-margin-right` in pixels. Initial value: 0.
  public var scrollMarginRight: Double {
    get { snap.value.scrollMarginRight }
    set { snap.value.scrollMarginRight = newValue }
  }

  /// `scroll-margin-top` in pixels. Initial value: 0.
  public var scrollMarginTop: Double {
    get { snap.value.scrollMarginTop }
    set { snap.value.scrollMarginTop = newValue }
  }

  /// `scroll-padding-bottom`, an inset of the scroll container's snapport
  /// (CSS Scroll Snap 1). Initial value: `auto`.
  public var scrollPaddingBottom: LengthPercentageOrAuto {
    get { snap.value.scrollPaddingBottom }
    set { snap.value.scrollPaddingBottom = newValue }
  }

  /// `scroll-padding-left`. Initial value: `auto`.
  public var scrollPaddingLeft: LengthPercentageOrAuto {
    get { snap.value.scrollPaddingLeft }
    set { snap.value.scrollPaddingLeft = newValue }
  }

  /// `scroll-padding-right`. Initial value: `auto`.
  public var scrollPaddingRight: LengthPercentageOrAuto {
    get { snap.value.scrollPaddingRight }
    set { snap.value.scrollPaddingRight = newValue }
  }

  /// `scroll-padding-top`. Initial value: `auto`.
  public var scrollPaddingTop: LengthPercentageOrAuto {
    get { snap.value.scrollPaddingTop }
    set { snap.value.scrollPaddingTop = newValue }
  }

  /// `scroll-snap-align` (CSS Scroll Snap 1). Initial value: `none`.
  public var scrollSnapAlign: ScrollSnapAlign {
    get { snap.value.scrollSnapAlign }
    set { snap.value.scrollSnapAlign = newValue }
  }

  /// `scroll-snap-stop` (CSS Scroll Snap 1). Initial value: `normal`.
  public var scrollSnapStop: ScrollSnapStop {
    get { snap.value.scrollSnapStop }
    set { snap.value.scrollSnapStop = newValue }
  }

  /// `scroll-snap-type` (CSS Scroll Snap 1). Initial value: `none`.
  public var scrollSnapType: ScrollSnapType {
    get { snap.value.scrollSnapType }
    set { snap.value.scrollSnapType = newValue }
  }
}
