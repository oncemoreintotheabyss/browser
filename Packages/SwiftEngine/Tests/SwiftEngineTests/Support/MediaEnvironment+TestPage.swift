import DisplayList
import Style

@testable import SwiftEngine

extension MediaEnvironment {
  /// A page shown at 800 by 600 on a display of one device pixel to the CSS pixel.
  static let testPage = MediaEnvironment(viewport: Size(width: 800, height: 600), scale: 1)
}
