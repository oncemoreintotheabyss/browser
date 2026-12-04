import DisplayList
import SwiftUI

/// Turns the pointer's presses and drags on the page into selection, and a
/// click that did not drag into following a link: a press puts the caret
/// (or selects a word, or a paragraph, when it is the second or third of a
/// quick run), a drag moves the focus, Shift extends the selection, and a
/// single click with neither follows the link under it, as in browsers.
struct SelectionPointer: ViewModifier {
  let page: SwiftPage

  /// Called on every press, to give the page the keyboard focus.
  let onPress: () -> Void

  /// How far, in points, the pointer moves before a press is a drag.
  private static let dragDistance = 3.0

  @State private var clicks = ClickCounter()
  @State private var press: (count: Int, isDragging: Bool)?
  @State private var isShiftDown = false

  func body(content: Content) -> some View {
    content
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged(changed)
          .onEnded(ended)
      )
      #if os(macOS)
        .onModifierKeysChanged(mask: .shift) { _, keys in
          isShiftDown = keys.contains(.shift)
        }
      #endif
  }

  private func changed(_ value: DragGesture.Value) {
    let location = Point(x: value.location.x, y: value.location.y)
    guard var current = press else {
      let start = Point(x: value.startLocation.x, y: value.startLocation.y)
      let count = clicks.press(at: start, time: value.time)
      press = (count, false)
      onPress()
      page.pressSelection(at: start, clickCount: count, extending: isShiftDown)
      return
    }
    let moved = hypot(value.translation.width, value.translation.height)
    guard current.isDragging || moved >= Self.dragDistance else { return }
    current.isDragging = true
    press = current
    page.dragSelection(to: location)
  }

  private func ended(_ value: DragGesture.Value) {
    defer { press = nil }
    guard let press, !press.isDragging, press.count == 1, !isShiftDown else { return }
    page.activateLink(at: Point(x: value.location.x, y: value.location.y))
  }
}
