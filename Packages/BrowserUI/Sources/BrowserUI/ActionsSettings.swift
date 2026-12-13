#if os(macOS)
  import BrowserData
  import SwiftUI

  /// Which actions the actions drawer shows, and what colors they are drawn in.
  struct ActionsSettings: View {
    let model: BrowserModel

    var body: some View {
      Form {
        Section("Enabled action icons") {
          ForEach(PageAction.groups.joined().map(\.self)) { action in
            Toggle(isOn: isShown(action)) {
              Label(action.settingsTitle, systemImage: action.symbol)
            }
          }
        }
        Section("Colors") {
          HStack(alignment: .top, spacing: 40) {
            coloringPicker("Unselected", keyPath: \.unselectedActionColoring)
            coloringPicker("Selected", keyPath: \.selectedActionColoring)
          }
        }
      }
      .formStyle(.grouped)
      .fixedSize(horizontal: false, vertical: true)
    }

    /// A column of radio buttons headed `title`.
    private func coloringPicker(
      _ title: String, keyPath: WritableKeyPath<DrawerSettings, ActionColoring>
    ) -> some View {
      VStack(alignment: .leading, spacing: 6) {
        Text(title)
          .font(.headline)
        Picker(title, selection: coloring(keyPath)) {
          ForEach(ActionColoring.allCases, id: \.self) { coloring in
            Text(coloring.title).tag(coloring)
          }
        }
        .pickerStyle(.radioGroup)
        .labelsHidden()
      }
    }

    private func isShown(_ action: PageAction) -> Binding<Bool> {
      Binding {
        model.settings.drawers.shows(action)
      } set: { isShown in
        var settings = model.settings
        settings.drawers.show(action, isShown)
        model.updateSettings(settings)
      }
    }

    private func coloring(_ keyPath: WritableKeyPath<DrawerSettings, ActionColoring>)
      -> Binding<ActionColoring>
    {
      Binding {
        model.settings.drawers[keyPath: keyPath]
      } set: { coloring in
        var settings = model.settings
        settings.drawers[keyPath: keyPath] = coloring
        model.updateSettings(settings)
      }
    }
  }
#endif
