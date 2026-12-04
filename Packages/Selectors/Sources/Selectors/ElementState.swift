/// The pseudo-classes whose truth only the host knows: user action, links,
/// form controls, and custom elements. The raw value is the name after the
/// colon.
///
/// This package parses them, serializes them, and counts them in
/// specificity. To match one it asks the host.
public enum ElementState: String, Sendable, Hashable, CaseIterable {
  case active
  case anyLink = "any-link"
  case checked
  case `default`
  case defined
  case disabled
  case enabled
  case focus
  case focusVisible = "focus-visible"
  case focusWithin = "focus-within"
  case hover
  case indeterminate
  case invalid
  case link
  case optional
  case placeholderShown = "placeholder-shown"
  case readOnly = "read-only"
  case readWrite = "read-write"
  case required
  case target
  case valid
  case visited

  /// Whether this is one of the user action pseudo-classes of Selectors
  /// Level 4, section 9, the only ones allowed after a pseudo-element
  /// (section 3.6.3).
  public var isUserAction: Bool {
    switch self {
    case .active, .focus, .focusVisible, .focusWithin, .hover: true
    default: false
    }
  }
}
