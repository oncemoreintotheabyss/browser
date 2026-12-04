import BrowserData
public import SwiftUI

/// The browser's settings: the home page, the search provider, and whether
/// the last session is restored at launch. Each change takes effect and is
/// saved at once; a home page as soon as what is typed is an address.
///
/// On macOS the app shows this in its `Settings` scene, which gives it
/// Command-Comma; on iOS a window shows it as a sheet.
public struct BrowserSettingsView: View {
  private let model: BrowserModel

  @State private var homePageText = ""

  public init(model: BrowserModel) {
    self.model = model
  }

  public var body: some View {
    Form {
      TextField("Home page", text: $homePageText, prompt: Text("None: new windows start empty"))
        .addressInputTraits()
        .onChange(of: homePageText, applyHomePage)
      Picker("Search with", selection: searchProvider) {
        ForEach(SearchProvider.builtIn, id: \.self) { provider in
          Text(provider.name).tag(provider)
        }
      }
      Toggle("Reopen windows and tabs from last time", isOn: restoresLastSession)
    }
    .formStyle(.grouped)
    .frame(minWidth: 420)
    .task {
      await model.load()
      homePageText = model.settings.homeURL?.absoluteString ?? ""
    }
  }

  private var searchProvider: Binding<SearchProvider> {
    Binding {
      model.settings.searchProvider
    } set: { provider in
      var settings = model.settings
      settings.searchProvider = provider
      model.updateSettings(settings)
    }
  }

  private var restoresLastSession: Binding<Bool> {
    Binding {
      model.settings.restoresLastSession
    } set: { restores in
      var settings = model.settings
      settings.restoresLastSession = restores
      model.updateSettings(settings)
    }
  }

  /// Takes the typed home page as an address the way the address bar would,
  /// as it is typed. Empty text means no home page; text that is not an
  /// address (yet) is not applied.
  private func applyHomePage() {
    let text = homePageText.trimmingCharacters(in: .whitespaces)
    let url = TypedAddress(text: text).url
    guard text.isEmpty || url != nil, url != model.settings.homeURL else { return }

    var settings = model.settings
    settings.homeURL = url
    model.updateSettings(settings)
  }
}
