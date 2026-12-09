import WebKit

/// Whether this machine's WebKit can read a canvas back as a PNG at all.
/// On CI's virtual machines (macOS 27.0.1) `toDataURL` returns `"data:,"`,
/// the answer for a canvas with no backing store, even for a filled square;
/// there the vector icon falls back to the next candidate, and the tests
/// that expect a drawn icon are known issues rather than failures.
@MainActor
enum CanvasEncoding {
  static func works(in webPage: WebPage) async -> Bool {
    let script = """
      const canvas = document.createElement("canvas");
      canvas.width = 4;
      canvas.height = 4;
      canvas.getContext("2d").fillRect(0, 0, 4, 4);
      return canvas.toDataURL("image/png");
      """
    let result = try? await webPage.callJavaScript(script, contentWorld: .defaultClient)
    return (result as? String)?.hasPrefix("data:image/png;base64,") == true
  }
}
