import BrowserData
import SwiftUI

/// One visit in the history list: its site's icon, the page's title, its address, and when.
struct HistoryRow: View {
  let visit: HistoryVisit

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack {
        SiteIconView(url: visit.url)
        Text(visit.title.isEmpty ? visit.url.absoluteString : visit.title)
          .lineLimit(1)
        Spacer()
        Text(visit.visitedAt, format: .dateTime.month().day().hour().minute())
          .font(.caption)
          .foregroundStyle(.secondary)
      }
      Text(visit.url.absoluteString)
        .font(.caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .truncationMode(.middle)
    }
  }
}
