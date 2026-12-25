import SwiftUI

/// What can be seen of a flagged page while it is covered: its snapshot,
/// blurred past reading, or a plain background until there is one.
struct CoveredPagePicture: View {
  let snapshot: CGImage?

  /// How far the snapshot is blurred, as a share of the picture's width, so
  /// that a thumbnail hides as much as the whole page's cover does.
  private static let blurShare = 0.04

  var body: some View {
    Rectangle()
      .fill(.background)
      .overlay {
        GeometryReader { geometry in
          if let snapshot {
            Image(decorative: snapshot, scale: 1)
              .resizable()
              .scaledToFill()
              .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
              .blur(radius: geometry.size.width * Self.blurShare, opaque: true)
          }
        }
      }
      .clipped()
  }
}
