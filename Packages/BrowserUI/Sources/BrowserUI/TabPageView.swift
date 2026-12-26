import EngineInterface
import SwiftUI

/// A tab's page, with its article over it in Reader mode. The page stays
/// underneath, out of sight and reach, so that turning Reader mode off shows it at
/// once, where it was scrolled to.
struct TabPageView: View {
  let tab: BrowserTabViewModel

  var body: some View {
    let article = tab.reader.article
    ZStack {
      tab.page.contentView
        // Seen until the article has loaded, so that there is no blank
        // between them, and then hidden: the article need not cover it all.
        .opacity(article?.isLoading == false ? 0 : 1)
        .disabled(article != nil)
        .accessibilityHidden(article != nil)
      if let article {
        article.contentView
          .id(ObjectIdentifier(article))
      }
    }
  }
}
