import SwiftUI

/// The downloads in a sheet, where there is no Downloads window (iOS).
struct DownloadsSheet: View {
  let list: DownloadList

  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      DownloadListView(list: list)
        .navigationTitle("Downloads")
        .toolbar {
          ToolbarItem(placement: .confirmationAction) {
            Button("Done") { dismiss() }
          }
        }
    }
    .frame(minWidth: 360, idealWidth: 420, minHeight: 320, idealHeight: 440)
  }
}
