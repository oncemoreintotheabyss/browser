import StyleOutput

/// The used width and height of a replaced element's content box.
///
/// [CSS 2, section 10.3.2](https://drafts.csswg.org/css2/#inline-replaced-width)
/// gives the width, [section 10.6.2](https://drafts.csswg.org/css2/#inline-replaced-height)
/// the height, and sections [10.4](https://drafts.csswg.org/css2/#min-max-widths)
/// and [10.7](https://drafts.csswg.org/css2/#min-max-heights) apply the
/// minimum and maximum sizes. The same rules size block-level, floating,
/// and inline replaced elements (sections 10.3.4, 10.3.6, 10.6.2).
struct ReplacedSize: Hashable, Sendable {
  var width: Double
  var height: Double

  /// The natural width, height, and aspect ratio `content` has, as Layout
  /// uses them.
  ///
  /// An image that has not loaded (no `image` and no natural size) is
  /// taken to be 0 by 0, as browsers show an `img` that is still loading
  /// and has no `width` and `height`: the HTML standard's rendering section
  /// leaves an `img` that "represents nothing" without content. CSS 2's 300
  /// by 150 is for content that is there but has no natural size.
  struct Natural: Hashable, Sendable {
    var width: Double?
    var height: Double?
    var ratio: Double?

    init(_ content: ReplacedContent) {
      let isMissing =
        content.image == nil && content.naturalWidth == nil && content.naturalHeight == nil
      width = isMissing ? 0 : content.naturalWidth
      height = isMissing ? 0 : content.naturalHeight
      ratio = content.naturalAspectRatio
    }
  }

  /// The limits of section 10.4's table, as content-box sizes.
  struct Limits: Hashable, Sendable {
    var minimumWidth = 0.0
    var maximumWidth = Double.infinity
    var minimumHeight = 0.0
    var maximumHeight = Double.infinity

    /// `width` held within the limits, of which the minimum wins.
    func width(_ width: Double) -> Double {
      max(min(width, maximumWidth), minimumWidth)
    }

    /// `height` held within the limits, of which the minimum wins.
    func height(_ height: Double) -> Double {
      max(min(height, maximumHeight), minimumHeight)
    }
  }

  /// The size from the specified `width` and `height` (nil for `auto`) and
  /// the natural dimensions, then held within `limits`.
  init(
    width specifiedWidth: Double?,
    height specifiedHeight: Double?,
    natural: Natural,
    limits: Limits
  ) {
    guard specifiedWidth == nil, specifiedHeight == nil else {
      // Sections 10.4 and 10.7. A limit stands in for the size it limits, so the `auto` one of
      // the two follows from the other's used value, and then meets its own limits.
      let tentative = Self.tentative(
        width: specifiedWidth.map(limits.width), height: specifiedHeight.map(limits.height),
        natural: natural)
      width = limits.width(tentative.width)
      height = limits.height(tentative.height)
      return
    }
    self = Self.constrained(
      Self.tentative(width: nil, height: nil, natural: natural), by: limits)
  }

  private init(_ width: Double, _ height: Double) {
    self.width = width
    self.height = height
  }

  /// Section 10.3.2 and 10.6.2, before minimum and maximum sizes.
  ///
  /// Width: "If 'height' and 'width' both have computed values of 'auto'
  /// and the element also has an intrinsic width, then that intrinsic width
  /// is the used value of 'width'. [...] if 'width' has a computed value of
  /// 'auto', 'height' has some other computed value, and the element does
  /// have an intrinsic ratio; then the used value of 'width' is: (used
  /// height) * (intrinsic ratio). [...] Otherwise, if 'width' has a
  /// computed value of 'auto', and the element has an intrinsic width, then
  /// that intrinsic width is the used value of 'width'. Otherwise [...] the
  /// used value of 'width' becomes 300px."
  ///
  /// Height: "If 'height' and 'width' both have computed values of 'auto'
  /// and the element also has an intrinsic height, then that intrinsic
  /// height is the used value of 'height'. Otherwise, if 'height' has a
  /// computed value of 'auto', and the element has an intrinsic ratio then
  /// the used value of 'height' is: (used width) / (intrinsic ratio).
  /// Otherwise, if 'height' has a computed value of 'auto', and the element
  /// has an intrinsic height, then that intrinsic height is the used value
  /// of 'height'. Otherwise [...] the height of the largest rectangle that
  /// has a 2:1 ratio, has a height not greater than 150px, and has a width
  /// not greater than the device width."
  private static func tentative(width: Double?, height: Double?, natural: Natural) -> Self {
    switch (width, height) {
    case (.some(let width), .some(let height)):
      return Self(width, height)
    case (.some(let width), .none):
      return Self(width, natural.ratio.map { width / $0 } ?? natural.height ?? 150)
    case (.none, .some(let height)):
      return Self(natural.ratio.map { height * $0 } ?? natural.width ?? 300, height)
    case (.none, .none):
      if let naturalWidth = natural.width {
        return Self(naturalWidth, natural.height ?? natural.ratio.map { naturalWidth / $0 } ?? 150)
      }
      if let naturalHeight = natural.height {
        return Self(natural.ratio.map { naturalHeight * $0 } ?? 300, naturalHeight)
      }
      return Self(300, natural.ratio.map { 300 / $0 } ?? 150)
    }
  }

  /// Section 10.4's table, "for replaced elements with both 'width' and
  /// 'height' computed as 'auto'", which keeps the aspect ratio while
  /// meeting the limits. "Take the max-width and max-height as max(min,
  /// max) so that min ≤ max holds true."
  private static func constrained(_ size: Self, by limits: Limits) -> Self {
    let (width, height) = (size.width, size.height)
    let minimumWidth = limits.minimumWidth
    let minimumHeight = limits.minimumHeight
    let maximumWidth = max(minimumWidth, limits.maximumWidth)
    let maximumHeight = max(minimumHeight, limits.maximumHeight)
    guard width > 0, height > 0 else {
      return Self(
        min(max(width, minimumWidth), maximumWidth), min(max(height, minimumHeight), maximumHeight))
    }
    let tooWide = width > maximumWidth
    let tooNarrow = width < minimumWidth
    let tooTall = height > maximumHeight
    let tooShort = height < minimumHeight
    switch (tooWide, tooNarrow, tooTall, tooShort) {
    case (true, _, true, _):
      if maximumWidth / width <= maximumHeight / height {
        return Self(maximumWidth, max(minimumHeight, maximumWidth * height / width))
      }
      return Self(max(minimumWidth, maximumHeight * width / height), maximumHeight)
    case (_, true, _, true):
      if minimumWidth / width <= minimumHeight / height {
        return Self(min(maximumWidth, minimumHeight * width / height), minimumHeight)
      }
      return Self(minimumWidth, min(maximumHeight, minimumWidth * height / width))
    case (_, true, true, _):
      return Self(minimumWidth, maximumHeight)
    case (true, _, _, true):
      return Self(maximumWidth, minimumHeight)
    case (true, _, _, _):
      return Self(maximumWidth, max(maximumWidth * height / width, minimumHeight))
    case (_, true, _, _):
      return Self(minimumWidth, min(minimumWidth * height / width, maximumHeight))
    case (_, _, true, _):
      return Self(max(maximumHeight * width / height, minimumWidth), maximumHeight)
    case (_, _, _, true):
      return Self(min(minimumHeight * width / height, maximumWidth), minimumHeight)
    default:
      return size
    }
  }
}
