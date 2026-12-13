#if os(macOS)
  import BrowserData
  import SwiftUI

  /// Which layouts the tabs drawer offers, and how its snapshots are drawn.
  struct TabsSettings: View {
    let model: BrowserModel

    var body: some View {
      Form {
        Section("Enabled tab views") {
          ForEach(TabsLayout.allCases) { layout in
            Toggle(isOn: isShown(layout)) {
              Label(layout.settingsTitle, systemImage: layout.symbol)
            }
            // One layout always stays on.
            .disabled(drawers.isLastShown(layout))
          }
        }
        Section("Thumbnails") {
          stylePicker("Current", keyPath: \.currentThumbnails)
          stylePicker("Others", keyPath: \.otherThumbnails)
          Toggle("Dimmed", isOn: binding(\.dimsOtherTabs))
        }
      }
      .formStyle(.grouped)
      .fixedSize(horizontal: false, vertical: true)
    }

    private var drawers: DrawerSettings {
      model.settings.drawers
    }

    private func stylePicker(
      _ title: String, keyPath: WritableKeyPath<DrawerSettings, ThumbnailStyle>
    ) -> some View {
      Picker(title, selection: binding(keyPath)) {
        Text("Color").tag(ThumbnailStyle.color)
        Text("Grayscale").tag(ThumbnailStyle.grayscale)
      }
      .pickerStyle(.radioGroup)
    }

    private func isShown(_ layout: TabsLayout) -> Binding<Bool> {
      Binding {
        drawers.shows(layout)
      } set: { isShown in
        update { $0.show(layout, isShown) }
      }
    }

    private func binding<Value>(_ keyPath: WritableKeyPath<DrawerSettings, Value>) -> Binding<Value>
    {
      Binding {
        drawers[keyPath: keyPath]
      } set: { value in
        update { $0[keyPath: keyPath] = value }
      }
    }

    private func update(_ change: (inout DrawerSettings) -> Void) {
      var settings = model.settings
      change(&settings.drawers)
      model.updateSettings(settings)
    }
  }
#endif
