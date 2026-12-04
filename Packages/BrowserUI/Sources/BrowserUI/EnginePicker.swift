import EngineInterface
import SwiftUI

/// A menu that shows which engine renders a tab and switches it to another.
struct EnginePicker: View {
  let tab: BrowserTabViewModel
  let engines: [any Engine]

  var body: some View {
    Menu {
      ForEach(engines, id: \.identifier) { engine in
        Toggle(engine.name, isOn: isUsing(engine))
      }
    } label: {
      Label(tab.engineName, systemImage: "gearshape.2")
        .labelStyle(.titleAndIcon)
    }
    .fixedSize()
    .accessibilityLabel("Engine")
    .accessibilityValue(tab.engineName)
  }

  /// On for the engine the tab uses. Turning another one on switches to it;
  /// turning the current one off does nothing, since a tab always has one.
  private func isUsing(_ engine: any Engine) -> Binding<Bool> {
    Binding {
      tab.engineIdentifier == engine.identifier
    } set: { isOn in
      if isOn {
        tab.switchEngine(to: engine)
      }
    }
  }
}
