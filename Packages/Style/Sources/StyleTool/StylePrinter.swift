import DOM
import DocumentParser
import Foundation
import Style
import Typesetting

/// What `print-styles` does: an HTML file in, its computed styles out.
public enum StylePrinter {
  /// The output for `options`.
  public static func output(for options: StyleToolOptions) throws -> String {
    let html = try String(contentsOf: options.input, encoding: .utf8)
    let user = try options.userStylesheets.map {
      Stylesheet(parsing: try String(contentsOf: $0, encoding: .utf8), origin: .user)
    }
    return try output(html: html, options: options, userStylesheets: user)
  }

  /// The output for an HTML document already read.
  /// Font-relative units are measured with the system's fonts.
  public static func output(
    html: String,
    options: StyleToolOptions,
    userStylesheets: [Stylesheet] = []
  ) throws -> String {
    var document = DocumentTree()
    let root = document.parseDocument(html)
    let styled = StyleResolver.styleDocument(
      document.dom,
      document: root,
      environment: MediaEnvironment(width: options.width, height: options.height),
      stylesheets: userStylesheets,
      textMeasurer: TextMeasurer()
    )
    switch options.format {
    case .readable:
      return styled.dump(dom: document.dom)
    case .json:
      let encoder = JSONEncoder()
      encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
      return String(decoding: try encoder.encode(styled.tree), as: UTF8.self) + "\n"
    }
  }
}
