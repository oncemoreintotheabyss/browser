extension ComputedStyle {
  /// How many lines `-webkit-line-clamp` cuts the box to, or nil when it cuts
  /// nothing: it "only takes effect if the specified value of the display
  /// property is -webkit-box or -webkit-inline-box and the value of the
  /// -webkit-box-orient property is vertical"
  /// ([CSS Overflow 4, section 5.1.1](https://drafts.csswg.org/css-overflow-4/#propdef--webkit-line-clamp)).
  public var lineClamp: Int? {
    guard case .box(_, .webkitBox, _) = display, webkitBoxOrient == .vertical,
      case .integer(let count) = webkitLineClamp
    else { return nil }
    return count
  }

  /// `display` with `-webkit-box` resolved: a block container when its lines
  /// are clamped (CSS Overflow 4, section 5.3), and a flex container
  /// otherwise, which is what the
  /// [Compatibility Standard](https://compat.spec.whatwg.org/#css-keyword-mappings)
  /// maps it to.
  public var displayWithoutWebKitBox: Display {
    guard case .box(let outside, .webkitBox, let isListItem) = display else { return display }
    return .box(
      outside: outside, inside: lineClamp == nil ? .flex : .flowRoot, isListItem: isListItem)
  }

  /// The `flex-direction` of a `-webkit-box`: a column when it is vertical.
  public var webkitBoxDirection: FlexDirection {
    switch webkitBoxOrient {
    case .blockAxis, .vertical: .column
    case .horizontal, .inlineAxis: .row
    }
  }

  /// `display` as `getComputedStyle()` gives it: `-webkit-box` stays as it is
  /// unless its lines are clamped.
  public var resolvedDisplay: Display {
    lineClamp == nil ? display : displayWithoutWebKitBox
  }
}
