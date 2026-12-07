import EngineInterface
import Foundation
import WebKit

/// Draws an SVG icon into a PNG inside the page, since the system's image
/// decoders cannot read SVG and WebKit can: the image is drawn on a canvas
/// at the preferred size and read back as a PNG data URL.
@MainActor
struct WebKitVectorIcon {
  /// Takes `url` and `size`; returns a PNG data URL, or throws when the
  /// image does not load or taints the canvas (an SVG from another origin
  /// without CORS).
  static let drawScript = """
    const image = new Image();
    image.src = url;
    await image.decode();
    const canvas = document.createElement("canvas");
    canvas.width = size;
    canvas.height = size;
    canvas.getContext("2d").drawImage(image, 0, 0, size, size);
    return canvas.toDataURL("image/png");
    """

  let webPage: WebPage

  /// The SVG at `url` as a PNG of ``IconLink/preferredPixelSize``, or `nil`.
  func icon(at url: URL) async -> PageIcon? {
    let arguments: [String: Any] = ["url": url.absoluteString, "size": IconLink.preferredPixelSize]
    let result = try? await webPage.callJavaScript(
      Self.drawScript, arguments: arguments, contentWorld: .defaultClient)
    let prefix = "data:image/png;base64,"
    guard let dataURL = result as? String, dataURL.hasPrefix(prefix),
      let data = Data(base64Encoded: String(dataURL.dropFirst(prefix.count))),
      ImageData.isDecodable(data)
    else { return nil }

    return PageIcon(url: url, data: data)
  }
}
