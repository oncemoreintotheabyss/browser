import SwiftUI

/// The engine that renders a tab: a symbol as large as a site icon for
/// WebKit, else the engine's name.
struct EngineMark: View {
  let engineName: String

  var body: some View {
    if engineName == "WebKit" {
      Image(systemName: "square.2.layers.3d.fill")
        .resizable()
        .scaledToFit()
        .foregroundStyle(.secondary)
        .frame(width: 16, height: 16)
        .help(engineName)
    } else {
      Text(engineName)
        .font(.caption2)
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
  }
}
