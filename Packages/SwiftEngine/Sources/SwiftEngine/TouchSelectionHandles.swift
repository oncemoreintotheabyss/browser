#if os(iOS)
  import DisplayList
  import SwiftUI

  /// The two handles of a touch selection, each a bar along the caret with
  /// a knob, and the bar of actions above the selection.
  struct TouchSelectionHandles: View {
    let page: SwiftPage
    let start: CaretRect
    let end: CaretRect

    var body: some View {
      ZStack(alignment: .topLeading) {
        handle(at: start, knobOnTop: true, moving: .start)
        handle(at: end, knobOnTop: false, moving: .end)
        actions
          .offset(x: start.left, y: max(0, start.top - 44))
      }
    }

    private func handle(at caret: CaretRect, knobOnTop: Bool, moving end: SelectionEnd)
      -> some View
    {
      VStack(spacing: 0) {
        if knobOnTop { knob }
        Rectangle()
          .fill(.tint)
          .frame(width: 2, height: caret.height)
        if !knobOnTop { knob }
      }
      .frame(width: 24)
      .contentShape(.rect)
      .offset(x: caret.left - 12, y: caret.top - (knobOnTop ? 10 : 0))
      .gesture(
        DragGesture(coordinateSpace: .named(TouchSelection.space)).onChanged { value in
          page.moveSelectionEnd(end, to: Point(x: value.location.x, y: value.location.y))
        })
    }

    private var knob: some View {
      Circle()
        .fill(.tint)
        .frame(width: 10, height: 10)
    }

    private var actions: some View {
      HStack(spacing: 16) {
        ShareLink(item: page.selectedText) {
          Label("Copy", systemImage: "doc.on.doc")
        }
        Button("Select All", action: page.selectAll)
      }
      .labelStyle(.titleOnly)
      .font(.callout)
      .padding(.horizontal, 14)
      .padding(.vertical, 8)
      .background(.regularMaterial, in: .capsule)
      .fixedSize()
    }
  }
#endif
