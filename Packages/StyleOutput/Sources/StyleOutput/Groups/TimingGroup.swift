/// The times of transitions and animations, each a list with one entry per
/// transition or animation, in seconds. None of them inherit. Nothing runs
/// transitions or animations yet; Style computes them for
/// `getComputedStyle()`.
struct TimingGroup: Hashable, Sendable {
  var animationDelay = [0.0]
  var animationDuration = [0.0]
  var transitionDelay = [0.0]
  var transitionDuration = [0.0]

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    animationDelay = try container.value(of: .animationDelay, default: animationDelay)
    animationDuration = try container.value(of: .animationDuration, default: animationDuration)
    transitionDelay = try container.value(of: .transitionDelay, default: transitionDelay)
    transitionDuration = try container.value(
      of: .transitionDuration, default: transitionDuration)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(animationDelay, as: .animationDelay, unless: initial.animationDelay)
    try container.encode(
      animationDuration, as: .animationDuration, unless: initial.animationDuration)
    try container.encode(transitionDelay, as: .transitionDelay, unless: initial.transitionDelay)
    try container.encode(
      transitionDuration, as: .transitionDuration, unless: initial.transitionDuration)
  }
}

extension ComputedStyle {
  /// `animation-delay`, in seconds, one per animation. Initial value: `0s`.
  public var animationDelay: [Double] {
    get { timing.value.animationDelay }
    set { timing.value.animationDelay = newValue }
  }

  /// `animation-duration`, in seconds, one per animation. Initial value:
  /// `0s`.
  public var animationDuration: [Double] {
    get { timing.value.animationDuration }
    set { timing.value.animationDuration = newValue }
  }

  /// `transition-delay`, in seconds, one per transition. Initial value:
  /// `0s`.
  public var transitionDelay: [Double] {
    get { timing.value.transitionDelay }
    set { timing.value.transitionDelay = newValue }
  }

  /// `transition-duration`, in seconds, one per transition. Initial value:
  /// `0s`.
  public var transitionDuration: [Double] {
    get { timing.value.transitionDuration }
    set { timing.value.transitionDuration = newValue }
  }
}
