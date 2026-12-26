import SwiftUI

/// Says that Reader mode found no article on the page.
struct NoArticleNotice: View {
  private static let text = "No article found on this page"

  var body: some View {
    Text(Self.text)
      .font(.headline)
      .padding(.horizontal, 20)
      .padding(.vertical, 12)
      .background(.regularMaterial, in: .capsule)
      .allowsHitTesting(false)
      .onAppear { AccessibilityNotification.Announcement(Self.text).post() }
  }
}
