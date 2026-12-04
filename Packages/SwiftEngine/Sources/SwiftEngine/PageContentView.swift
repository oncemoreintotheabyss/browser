import DisplayList
import SwiftUI

/// The content view of a `SwiftPage`: its rendering in a scroll view, with
/// clicks on links followed and the pointer showing where links are.
///
/// The scroll view's size is the page's viewport; when it or the display's
/// scale changes, the page lays itself out again.
struct PageContentView: View {
  let page: SwiftPage

  @Environment(\.displayScale) private var displayScale

  var body: some View {
    ScrollView(.vertical) {
      if let rendered = page.rendered {
        PageCanvas(rendered: rendered, shownCount: page.renderer.shownCount)
          .equatable()
          .onTapGesture { location in
            page.activateLink(at: Point(x: location.x, y: location.y))
          }
          .onContinuousHover { phase in
            switch phase {
            case .active(let location): page.hover(at: Point(x: location.x, y: location.y))
            case .ended: page.hover(at: nil)
            }
          }
          .linkPointer(isOverLink: page.hoveredLink != nil)
      }
    }
    .id(page.renderer.documentCount)
    .onGeometryChange(for: CGSize.self) { proxy in
      proxy.size
    } action: { size in
      page.viewportDidChange(to: Size(width: size.width, height: size.height), scale: displayScale)
    }
    .onChange(of: displayScale) {
      page.viewportDidChange(to: page.viewport.size, scale: displayScale)
    }
  }
}
