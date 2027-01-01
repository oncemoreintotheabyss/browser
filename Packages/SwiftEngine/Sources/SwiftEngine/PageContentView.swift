import DisplayList
import SwiftUI

/// The content view of a `SwiftPage`: its rendering in a scroll view, with
/// clicks on links followed and the pointer showing where links are.
///
/// The scroll view's size is the page's viewport; when it or the display's
/// scale changes, the page lays itself out again. It tells the page where it
/// is scrolled and scrolls where the page asks.
struct PageContentView: View {
  let page: SwiftPage

  @Environment(\.displayScale) private var displayScale

  /// Where the scroll view is scrolled; moved when the page asks. A new
  /// view of the same page, as when its tab is selected again, starts where
  /// the page was scrolled.
  @State private var position: ScrollPosition

  init(page: SwiftPage) {
    self.page = page
    _position = State(initialValue: ScrollPosition(y: page.contentViewScrollOffset))
  }

  /// Whether the page has the keyboard focus, which a click gives it: the
  /// scrolling keys work only then, so they never reach the address bar.
  @FocusState private var isFocused: Bool

  var body: some View {
    ScrollView(.vertical) {
      if let rendered = page.rendered {
        PageCanvas(
          rendered: rendered, shownCount: page.renderer.shownCount, images: page.bandImages
        )
        .equatable()
        #if os(iOS)
          .modifier(TouchSelection(page: page))
        #else
          .modifier(SelectionPointer(page: page) { isFocused = true })
        #endif
        .onContinuousHover { phase in
          switch phase {
          case .active(let location): page.hover(at: Point(x: location.x, y: location.y))
          case .ended: page.hover(at: nil)
          }
        }
        .linkPointer(isOverLink: page.hoveredLink != nil)
        // Zoom: the canvas is laid out in page units and shown larger.
        // Pointer locations above are read before the scale, so they stay
        // in page units.
        .scaleEffect(page.zoom, anchor: .topLeading)
        .frame(
          width: rendered.contentSize.width * page.zoom,
          height: rendered.contentSize.height * page.zoom,
          alignment: .topLeading
        )
        // Until a resize's new rendering is ready, the old one stays where
        // it was, from the top left, clipped by the scroll view or with
        // space beside it, rather than centered by the scroll view.
        .frame(maxWidth: .infinity, alignment: .topLeading)
        // A new document gets a new canvas, so the lazy stack keeps no
        // heights from the last one. The scroll view itself is kept:
        // tearing it down wrote its old offset back into `position`
        // after the new document's scroll request.
        .id(page.renderer.documentCount)
      }
    }
    // The viewport is the space the page is given, never the size of what
    // it shows. Without the minimums the frame takes the old rendering's
    // size when the window gets smaller, so the page is never told it shrank.
    .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
    .scrollTargetBehavior(SnappingScroll(snapping: page.rendered?.snapping, zoom: page.zoom))
    .scrollIndicators(page.rendered?.viewportScrolling.indicators ?? .automatic)
    .scrollBounceBehavior(page.rendered?.viewportScrolling.bounce ?? .automatic)
    .focusable()
    .focusEffectDisabled()
    .focused($isFocused)
    .modifier(SelectionCommands(page: page))
    .onKeyPress(keys: KeyboardScroll.keys) { press in
      guard let scroll = KeyboardScroll(key: press.key, modifiers: press.modifiers) else {
        return .ignored
      }
      page.scroll(scroll)
      return .handled
    }
    .scrollPosition($position)
    .onScrollGeometryChange(for: Double.self) { geometry in
      geometry.contentOffset.y + geometry.contentInsets.top
    } action: { _, offset in
      page.scrollPositionDidChange(to: offset)
    }
    .onChange(of: page.scrollRequest) { _, request in
      guard let request else { return }
      position.scrollTo(y: request.position)
    }
    .onGeometryChange(for: CGSize.self) { proxy in
      proxy.size
    } action: { size in
      page.viewportDidChange(to: Size(width: size.width, height: size.height), scale: displayScale)
    }
    .onAppear { page.visibleViewCount += 1 }
    .onDisappear { page.visibleViewCount -= 1 }
    .onChange(of: displayScale) {
      guard let size = page.viewport?.size else { return }
      page.viewportDidChange(to: size, scale: displayScale)
    }
  }
}
