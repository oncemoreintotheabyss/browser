import EngineInterface
import SwiftUI

/// The engine that renders a tab: its symbol, as large as a site icon, when
/// it has one, else its name.
struct EngineMark: View {
  let engine: any Engine

  var body: some View {
    if let symbolName = engine.symbolName {
      Image(systemName: symbolName)
        .resizable()
        .scaledToFit()
        .foregroundStyle(.secondary)
        .frame(width: 16, height: 16)
        .help(engine.name)
    } else {
      Text(engine.name)
        .font(.caption2)
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
  }
}
