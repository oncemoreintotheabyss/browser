import SwiftUI

/// The Edit menu's Copy and Select All for a page that has the keyboard
/// focus, and the system's selection color for its highlight.
///
/// On macOS the menu items reach the focused view through SwiftUI's
/// `onCopyCommand` and `onCommand` (by the `selectAll:` action's name,
/// since its selector is AppKit's). iOS has neither; see `AGENT.md`.
struct SelectionCommands: ViewModifier {
  let page: SwiftPage

  /// How opaque the accent color is under selected text: about what macOS
  /// uses for its own selected text background.
  static let highlightOpacity = 0.3

  @Environment(\.self) private var environment

  func body(content: Content) -> some View {
    content
      #if os(macOS)
        .onCopyCommand {
          let text = page.selectedText
          guard !text.isEmpty else { return [] }
          return [NSItemProvider(object: text as NSString)]
        }
        .onCommand(NSSelectorFromString("selectAll:")) {
          page.selectAll()
        }
      #endif
      .onAppear(perform: updateColor)
      .onChange(of: environment.colorScheme) { updateColor() }
  }

  private func updateColor() {
    let accent = Color.accentColor.resolve(in: environment)
    page.selectionColor = DisplayListColor(
      red: Double(accent.red),
      green: Double(accent.green),
      blue: Double(accent.blue),
      alpha: Self.highlightOpacity
    )
  }
}
