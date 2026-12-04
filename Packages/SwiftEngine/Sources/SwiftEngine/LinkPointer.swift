import SwiftUI

extension View {
  /// Shows the pointing hand over a link, where there is a pointer to show
  /// it: SwiftUI's `pointerStyle` is macOS-only, and on iPadOS the pointer
  /// keeps its system shape.
  func linkPointer(isOverLink: Bool) -> some View {
    #if os(macOS)
      pointerStyle(isOverLink ? .link : nil)
    #else
      self
    #endif
  }
}
