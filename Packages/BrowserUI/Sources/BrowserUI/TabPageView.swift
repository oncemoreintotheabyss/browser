import EngineInterface
import SwiftUI

/// A tab's page, with its article over it in Reader mode. The page stays
/// underneath, out of reach, so that turning Reader mode off shows it at
/// once, where it was scrolled to.
struct TabPageView: View {
  let tab: BrowserTabViewModel

  var body: some View {
    let article = tab.reader.article
    ZStack {
      tab.page.contentView
        .disabled(article != nil)
        .allowsHitTesting(article == nil)
        .accessibilityHidden(article != nil)
      if let article {
        article.contentView
          .id(ObjectIdentifier(article))
      }
    }
  }
}
