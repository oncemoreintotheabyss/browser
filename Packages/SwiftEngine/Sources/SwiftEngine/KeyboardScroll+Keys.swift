import SwiftUI

extension KeyboardScroll {
  /// The keys the content view listens to for scrolling.
  static let keys: Set<KeyEquivalent> = [
    .downArrow, .end, .home, .pageDown, .pageUp, .space, .upArrow,
  ]

  /// The scroll a key asks for, or nil for a key, or a key with modifiers,
  /// that does not scroll. Shift turns space into page up; command turns
  /// the up and down arrows into home and end, as on macOS. Caps lock, and
  /// the numeric pad flag that arrow keys carry, are ignored.
  init?(key: KeyEquivalent, modifiers: EventModifiers) {
    switch (key, modifiers.intersection([.command, .control, .option, .shift])) {
    case (.downArrow, []): self = .lineDown
    case (.downArrow, .command): self = .bottom
    case (.end, []): self = .bottom
    case (.home, []): self = .top
    case (.pageDown, []): self = .pageDown
    case (.pageUp, []): self = .pageUp
    case (.space, []): self = .pageDown
    case (.space, .shift): self = .pageUp
    case (.upArrow, []): self = .lineUp
    case (.upArrow, .command): self = .top
    default: return nil
    }
  }
}
