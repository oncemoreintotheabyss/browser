import SwiftUI

/// The settings in a sheet with a Done button, for where there is no
/// settings window.
struct SettingsSheet: View {
  let model: BrowserModel

  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      BrowserSettingsView(model: model)
        .navigationTitle("Settings")
        .toolbar {
          ToolbarItem(placement: .confirmationAction) {
            Button("Done") { dismiss() }
          }
        }
    }
  }
}
