#if os(iOS)
  import DisplayList
  import SwiftUI

  /// Turns touches on the page into selection, on iOS and iPadOS: a tap
  /// follows a link (or drops the selection), a long press selects the word
  /// under it and, dragged on, extends the selection; handles at the
  /// selection's ends move them; a bar above it offers Copy and Select All.
  ///
  /// SwiftUI has no edit menu or pasteboard without UIKit, so Copy goes
  /// through `ShareLink`, whose sheet has Copy, and a hardware keyboard's
  /// Command-C through `copyable`.
  struct TouchSelection: ViewModifier {
    let page: SwiftPage

    /// The page's coordinate space, which handles and gestures share.
    static let space = "SwiftEngine.page"

    @State private var isExtending = false

    func body(content: Content) -> some View {
      content
        .coordinateSpace(.named(Self.space))
        .gesture(tap)
        .gesture(longPressThenDrag)
        .overlay(alignment: .topLeading) {
          if let ends = page.selectionEnds {
            TouchSelectionHandles(page: page, start: ends.start, end: ends.end)
          }
        }
        .copyable([page.selectedText].filter { !$0.isEmpty })
    }

    private var tap: some Gesture {
      SpatialTapGesture(coordinateSpace: .named(Self.space)).onEnded { value in
        guard page.selectionEnds == nil else { return page.clearSelection() }

        page.activateLink(at: Point(x: value.location.x, y: value.location.y))
      }
    }

    private var longPressThenDrag: some Gesture {
      LongPressGesture(minimumDuration: 0.4)
        .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space)))
        .onChanged { value in
          guard case .second(true, let drag?) = value else { return }

          let point = Point(x: drag.location.x, y: drag.location.y)
          if isExtending {
            page.moveSelectionEnd(.end, to: point)
          } else {
            isExtending = true
            page.selectWord(at: point)
          }
        }
        .onEnded { _ in isExtending = false }
    }
  }
#endif
