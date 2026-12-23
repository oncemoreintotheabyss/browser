/// Where the jumps of a `steps()` easing function fall. `start` and `end`
/// are kept apart from `jump-start` and `jump-end`, which they behave as,
/// because they serialize as written.
///
/// [CSS Easing 2, section 4](https://drafts.csswg.org/css-easing-2/#step-easing-functions)
///
/// In JSON: the keyword.
public enum StepPosition: String, Sendable, Hashable, Codable, CaseIterable {
  case end
  case jumpBoth = "jump-both"
  case jumpEnd = "jump-end"
  case jumpNone = "jump-none"
  case jumpStart = "jump-start"
  case start
}
