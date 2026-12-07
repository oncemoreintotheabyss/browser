import BrowserData
import SwiftUI

/// One bookmark or folder in the bookmarks list.
struct BookmarkRow: View {
  let item: BookmarkItem

  var body: some View {
    if let url = item.url {
      VStack(alignment: .leading, spacing: 2) {
        Label {
          Text(item.title)
        } icon: {
          SiteIconView(url: url)
        }
        .lineLimit(1)
        Text(url.absoluteString)
          .font(.caption)
          .foregroundStyle(.secondary)
          .lineLimit(1)
          .truncationMode(.middle)
      }
    } else {
      Label(item.title, systemImage: "folder")
        .lineLimit(1)
    }
  }
}
