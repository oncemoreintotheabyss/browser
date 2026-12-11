import SwiftUI

/// The button that opens a new tab. When the window has more than one
/// engine, it is also a menu for choosing which engine the new tab uses.
struct NewTabButton: View {
  let viewModel: BrowserWindowViewModel

  var body: some View {
    // On macOS a new tab uses the default engine, and the View menu switches it.
    #if os(iOS)
      let offersEngineChoice = viewModel.offersEngineChoice
    #else
      let offersEngineChoice = false
    #endif
    if offersEngineChoice {
      Menu {
        ForEach(viewModel.engines, id: \.identifier) { engine in
          Button("New \(engine.name) Tab") {
            viewModel.openTab(engine: engine)
          }
        }
      } label: {
        Label("New Tab", systemImage: "plus")
      } primaryAction: {
        viewModel.openTab()
      }
      .fixedSize()
    } else {
      Button("New Tab", systemImage: "plus") {
        viewModel.openTab()
      }
    }
  }
}
