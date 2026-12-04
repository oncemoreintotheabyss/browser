import BrowserData
import Foundation
import SwiftUI

/// Bookmarks as menu items: a button per bookmark and a submenu per folder.
struct BookmarkMenuItems: View {
  let nodes: [BookmarkNode]
  let open: (URL) -> Void

  var body: some View {
    ForEach(nodes) { node in
      if let url = node.item.url {
        Button(node.item.title) {
          open(url)
        }
      } else {
        Menu(node.item.title) {
          // Erased, because a view cannot contain its own type directly.
          AnyView(BookmarkMenuItems(nodes: node.children, open: open))
        }
      }
    }
  }
}
