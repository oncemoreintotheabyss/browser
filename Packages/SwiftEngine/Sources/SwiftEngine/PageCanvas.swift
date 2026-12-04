import DisplayList
import Raster
import SwiftUI

/// A rendered page drawn band by band in a lazy stack, so only the bands
/// that scroll into view are drawn.
///
/// Equal when it shows the same rendering, so that changes around it (the
/// pointer moving over a link) do not draw the page again.
struct PageCanvas: View, Equatable {
  let rendered: RenderedPage

  /// Which rendering of the page this is: see `PageRenderingState`.
  let shownCount: Int

  nonisolated static func == (left: Self, right: Self) -> Bool {
    left.shownCount == right.shownCount
  }

  var body: some View {
    let bands = PageBands(displayList: rendered.displayList, contentSize: rendered.contentSize)
    LazyVStack(spacing: 0) {
      ForEach(0..<bands.count, id: \.self) { index in
        DisplayListView(bands.displayList(ofBand: index), size: bands.size(ofBand: index))
      }
    }
    // The whole content's height, so the scroll view never works from the
    // lazy stack's estimate of the bands it has not made yet.
    .frame(height: rendered.contentSize.height, alignment: .top)
  }
}
