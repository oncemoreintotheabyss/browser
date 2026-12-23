/// The times and easing functions of transitions and animations, each a
/// list with one entry per transition or animation, times in seconds. None
/// of them inherit. Nothing runs transitions or animations yet; Style
/// computes them for `getComputedStyle()`.
struct TimingGroup: Hashable, Sendable {
  var animationDelay = [0.0]
  var animationDuration = [0.0]
  var animationTimingFunction = [EasingFunction.ease]
  var transitionDelay = [0.0]
  var transitionDuration = [0.0]
  var transitionTimingFunction = [EasingFunction.ease]

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    animationDelay = try container.value(of: .animationDelay, default: animationDelay)
    animationDuration = try container.value(of: .animationDuration, default: animationDuration)
    animationTimingFunction = try container.value(
      of: .animationTimingFunction, default: animationTimingFunction)
    transitionDelay = try container.value(of: .transitionDelay, default: transitionDelay)
    transitionDuration = try container.value(
      of: .transitionDuration, default: transitionDuration)
    transitionTimingFunction = try container.value(
      of: .transitionTimingFunction, default: transitionTimingFunction)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(animationDelay, as: .animationDelay, unless: initial.animationDelay)
    try container.encode(
      animationDuration, as: .animationDuration, unless: initial.animationDuration)
    try container.encode(
      animationTimingFunction, as: .animationTimingFunction,
      unless: initial.animationTimingFunction)
    try container.encode(transitionDelay, as: .transitionDelay, unless: initial.transitionDelay)
    try container.encode(
      transitionDuration, as: .transitionDuration, unless: initial.transitionDuration)
    try container.encode(
      transitionTimingFunction, as: .transitionTimingFunction,
      unless: initial.transitionTimingFunction)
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

  /// `animation-timing-function`, one per animation. Initial value:
  /// `ease`.
  public var animationTimingFunction: [EasingFunction] {
    get { timing.value.animationTimingFunction }
    set { timing.value.animationTimingFunction = newValue }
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

  /// `transition-timing-function`, one per transition. Initial value:
  /// `ease`.
  public var transitionTimingFunction: [EasingFunction] {
    get { timing.value.transitionTimingFunction }
    set { timing.value.transitionTimingFunction = newValue }
  }
}
