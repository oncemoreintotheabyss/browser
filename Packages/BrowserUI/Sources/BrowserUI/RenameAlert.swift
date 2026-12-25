import BrowserData
import SwiftUI

/// Asks for a bookmark's or folder's new name, in the lists that show them.
struct RenameAlert: ViewModifier {
  /// Which item is being renamed, and the name typed so far.
  struct Renaming {
    fileprivate var item: BookmarkItem?
    fileprivate var title = ""

    /// Asks for a new name for `item`, starting from the one it has.
    mutating func start(_ item: BookmarkItem) {
      title = item.title
      self.item = item
    }
  }

  @Binding var renaming: Renaming
  let rename: (BookmarkItem.ID, String) async -> Void

  func body(content: Content) -> some View {
    content.alert("Rename", isPresented: isPresented) {
      TextField("Name", text: $renaming.title)
      Button("Rename", action: finish)
      Button("Cancel", role: .cancel) {}
    }
  }

  private var isPresented: Binding<Bool> {
    Binding {
      renaming.item != nil
    } set: { isPresented in
      if !isPresented {
        renaming.item = nil
      }
    }
  }

  private func finish() {
    guard let item = renaming.item else { return }

    let title = renaming.title
    Task { await rename(item.id, title) }
  }
}
