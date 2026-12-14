/// Which side of the address field the suggestions open on. The best
/// suggestion is always the one next to the field.
enum AddressSuggestionPlacement {
  /// Opening upward, the best at the bottom: macOS, where the address
  /// capsule is at the bottom of the window.
  case aboveField

  /// Opening downward, the best at the top: iOS and iPadOS, where the
  /// address bar is at the top.
  case belowField

  /// Where this platform's address bar puts them.
  static var platform: Self {
    #if os(macOS)
      .aboveField
    #else
      .belowField
    #endif
  }
}
