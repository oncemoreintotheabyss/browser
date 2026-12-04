import SwiftUI

/// The contents of the About window: the app's symbol, name, and version.
struct AboutView: View {
  let info: AboutInfo

  var body: some View {
    VStack(spacing: 12) {
      Image(systemName: "globe.desk.fill")
        .font(.system(size: 44))
        .foregroundStyle(.white)
        .frame(width: 80, height: 80)
        .background(
          LinearGradient(
            colors: [.pink, .purple, .blue],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          ),
          in: .rect(cornerRadius: 18)
        )
        .accessibilityHidden(true)
      Text(info.name)
        .font(.title)
        .bold()
      if let version = info.version {
        Text(version)
          .foregroundStyle(.secondary)
          .textSelection(.enabled)
      }
    }
    .padding(32)
    .frame(minWidth: 280)
  }
}
