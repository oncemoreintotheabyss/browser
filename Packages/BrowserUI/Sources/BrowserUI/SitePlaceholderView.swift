import SwiftUI

/// What stands in for a site's icon, `size` points wide and high.
struct SitePlaceholderView: View {
  let placeholder: SitePlaceholder
  let size: CGFloat

  var body: some View {
    content
      .frame(width: size, height: size)
      // Decoration, as a site's own icon is.
      .accessibilityHidden(true)
  }

  /// The font size whose emoji are as large as a site's icon. The system
  /// draws an emoji larger than its font size at small sizes, up to 1.23
  /// times, and just within it from 24 points up.
  private var emojiFontSize: CGFloat {
    size > 20 ? size : size * 0.8
  }

  @ViewBuilder private var content: some View {
    switch placeholder {
    case .emoji(let emoji):
      Text(emoji)
        .font(.system(size: emojiFontSize))
        .fixedSize()
    case .letter(let letter):
      // Drawn like the SF Symbols of letters: cut out of a filled square.
      RoundedRectangle(cornerRadius: size * 0.2)
        .fill(.secondary)
        .overlay {
          Text(letter)
            .font(.system(size: size * 0.66, weight: .medium, design: .rounded))
            // Fully opaque, to cut all the way through.
            .foregroundStyle(.black)
            .fixedSize()
            .blendMode(.destinationOut)
        }
        .compositingGroup()
    case .symbol(let name):
      Image(systemName: name)
        .resizable()
        .scaledToFit()
        .foregroundStyle(.secondary)
    }
  }
}
