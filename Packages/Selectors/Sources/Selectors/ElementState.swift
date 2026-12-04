/// The pseudo-classes whose truth only the host knows: user action, links,
/// form controls, dialogs and popovers, media elements, and custom
/// elements. The raw value is the name after the colon.
///
/// Selectors Level 4 defines most of them; the HTML Standard, section
/// 4.16.3, defines `:autofill`, `:modal`, `:open`, `:popover-open`, and the
/// media element ones.
///
/// This package parses them, serializes them, and counts them in
/// specificity. To match one it asks the host.
public enum ElementState: String, Sendable, Hashable, CaseIterable {
  case active
  case anyLink = "any-link"
  case autofill
  case buffering
  case checked
  case `default`
  case defined
  case disabled
  case enabled
  case focus
  case focusVisible = "focus-visible"
  case focusWithin = "focus-within"
  case hover
  case inRange = "in-range"
  case indeterminate
  case invalid
  case link
  case modal
  case muted
  case open
  case optional
  case outOfRange = "out-of-range"
  case paused
  case placeholderShown = "placeholder-shown"
  case playing
  case popoverOpen = "popover-open"
  case readOnly = "read-only"
  case readWrite = "read-write"
  case required
  case seeking
  case stalled
  case target
  case userInvalid = "user-invalid"
  case userValid = "user-valid"
  case valid
  case visited
  case volumeLocked = "volume-locked"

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
