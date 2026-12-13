import BrowserData
import SwiftUI

extension ActionColoring {
  /// The color to draw `action`'s symbol in; `nil` keeps the symbol's own
  /// colors.
  func color(for action: PageAction) -> Color? {
    switch self {
    case .blackAndWhite: .primary
    case .color: action.color
    case .system: .accentColor
    }
  }

  /// The name of the choice in Settings.
  var title: String {
    switch self {
    case .blackAndWhite: "Black and white"
    case .color: "Color"
    case .system: "System"
    }
  }
}
