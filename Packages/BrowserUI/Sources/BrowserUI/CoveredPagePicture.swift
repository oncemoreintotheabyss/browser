import BrowserData
import SwiftUI

/// What can be seen of a flagged page while it is covered, as Settings
/// says: its snapshot blurred or pixelated past reading, or a plain
/// background, which also stands in until there is a snapshot.
struct CoveredPagePicture: View {
  let snapshot: CGImage?

  @Environment(\.flaggedPageCover) private var cover

  /// How far the snapshot is blurred, as a share of the picture's width, so
  /// that a thumbnail hides as much as the whole page's cover does.
  private static let blurShare = 0.06

  /// How many squares a pixelated snapshot is across.
  private static let pixelColumns = 16

  var body: some View {
    Rectangle()
      .fill(.background)
      .overlay {
        GeometryReader { geometry in
          if let snapshot {
            picture(of: snapshot, size: geometry.size)
          }
        }
      }
      .clipped()
  }

  @ViewBuilder
  private func picture(of snapshot: CGImage, size: CGSize) -> some View {
    switch cover {
    case .blur:
      filling(size, with: Image(decorative: snapshot, scale: 1))
        .blur(radius: size.width * Self.blurShare, opaque: true)
    case .pixelate:
      if let pixelated = PixelatedImage.image(from: snapshot, columns: Self.pixelColumns) {
        filling(size, with: Image(decorative: pixelated, scale: 1).interpolation(.none))
      }
    case .opaque:
      EmptyView()
    }
  }

  /// `image` over all of `size`, its top showing.
  private func filling(_ size: CGSize, with image: Image) -> some View {
    image
      .resizable()
      .scaledToFill()
      .frame(width: size.width, height: size.height, alignment: .top)
  }
}
