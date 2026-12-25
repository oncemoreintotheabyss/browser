public import SwiftUI

/// The browser's settings. Each change takes effect and is saved at once.
///
/// On macOS the app shows this in its `Settings` scene, which gives it
/// Command-Comma, with a tab each for the general settings, the two
/// drawers, and flagged pages; on iOS a window shows the general settings as a sheet.
public struct BrowserSettingsView: View {
  private let model: BrowserModel

  public init(model: BrowserModel) {
    self.model = model
  }

  public var body: some View {
    #if os(macOS)
      TabView {
        Tab("General", systemImage: "gearshape") {
          GeneralSettings(model: model)
        }
        Tab("Tabs", systemImage: "sidebar.left") {
          TabsSettings(model: model)
        }
        Tab("Actions", systemImage: "sidebar.right") {
          ActionsSettings(model: model)
        }
        Tab("Flagged", systemImage: "flag") {
          FlaggedSettings(model: model)
        }
      }
      .frame(width: 460)
      .task { await model.load() }
    #else
      GeneralSettings(model: model)
    #endif
  }
}
