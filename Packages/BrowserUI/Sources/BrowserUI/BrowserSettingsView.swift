public import SwiftUI

/// The browser's settings. Each change takes effect and is saved at once.
///
/// On macOS the app shows this in its `Settings` scene, which gives it
/// Command-Comma; on iOS a window shows it as a sheet.
public struct BrowserSettingsView: View {
  private let model: BrowserModel

  public init(model: BrowserModel) {
    self.model = model
  }

  public var body: some View {
    GeneralSettings(model: model)
  }
}
