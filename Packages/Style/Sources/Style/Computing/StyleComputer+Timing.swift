import StyleOutput

extension StyleComputer {
  /// The animation and transition times and timing functions: lists, one
  /// per animation or transition, as specified.
  func computeTiming(
    _ value: SpecifiedValue, for property: StyleProperty, in style: inout ComputedStyle
  ) {
    switch (property, value) {
    case (.animationDelay, .times(let times)):
      style.update(\.animationDelay, to: times)
    case (.animationDuration, .times(let times)):
      // A duration may not be negative: a math function is clamped.
      style.update(\.animationDuration, to: times.map { max($0, 0) })
    case (.transitionDelay, .times(let times)):
      style.update(\.transitionDelay, to: times)
    case (.transitionDuration, .times(let times)):
      style.update(\.transitionDuration, to: times.map { max($0, 0) })
    case (.animationTimingFunction, .easingFunctions(let functions)):
      style.update(\.animationTimingFunction, to: functions)
    case (.transitionTimingFunction, .easingFunctions(let functions)):
      style.update(\.transitionTimingFunction, to: functions)
    default:
      break
    }
  }
}
