#if os(macOS)
  import BrowserData
  import SwiftUI

  /// How a flagged page is hidden.
  struct FlaggedSettings: View {
    let model: BrowserModel

    var body: some View {
      Form {
        Picker("Hide flagged pages", selection: cover) {
          Text("Blur").tag(FlaggedPageCover.blur)
          Text("Pixelate").tag(FlaggedPageCover.pixelate)
          Text("Opaque").tag(FlaggedPageCover.opaque)
        }
        .pickerStyle(.radioGroup)
      }
      .formStyle(.grouped)
      .fixedSize(horizontal: false, vertical: true)
    }

    private var cover: Binding<FlaggedPageCover> {
      Binding {
        model.settings.flaggedPageCover
      } set: { cover in
        var settings = model.settings
        settings.flaggedPageCover = cover
        model.updateSettings(settings)
      }
    }
  }
#endif
