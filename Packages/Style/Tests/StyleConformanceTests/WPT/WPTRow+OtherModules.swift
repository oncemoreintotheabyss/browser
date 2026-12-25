extension WPTRow {
  /// The property files of `css/css-borders`, which check what Style parses and computes.
  /// The rest of the directory is `RenderPage`'s row of the same name, which leaves this folder
  /// out.
  static let bordersParsing = WPTRow(
    name: "wpt css-borders", directory: "css/css-borders/parsing", spec: "css-borders-4"
  ) {
    ComputedStylePageTests.files(in: "css/css-borders/parsing")
  }

  /// The property files of `css/css-color-adjust`, which check what Style parses and computes.
  static let colorAdjustParsing = WPTRow(
    name: "wpt css-color-adjust", directory: "css/css-color-adjust/parsing",
    spec: "css-color-adjust-1"
  ) {
    ComputedStylePageTests.files(in: "css/css-color-adjust/parsing")
  }

  /// The property files of `css/css-content`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let contentParsing = WPTRow(
    name: "wpt css-content", directory: "css/css-content/parsing", spec: "css-content-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-content/parsing")
  }

  /// The property and gradient files of `css/css-images`, which check what Style parses and
  /// computes. The rest of the directory is `RenderPage`'s row of the same name, which leaves
  /// this folder out.
  static let imagesParsing = WPTRow(
    name: "wpt css-images", directory: "css/css-images/parsing", spec: "css-images-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-images/parsing")
  }

  /// The property files of `css/css-text-decor`, which check what Style parses and computes.
  /// The rest of the directory is `RenderPage`'s row of the same name, which leaves this folder
  /// out.
  static let textDecorParsing = WPTRow(
    name: "wpt css-text-decor", directory: "css/css-text-decor/parsing", spec: "css-text-decor-3"
  ) {
    ComputedStylePageTests.files(in: "css/css-text-decor/parsing")
  }

  /// The property files of `css/css-writing-modes`, which check what Style parses and computes.
  /// The rest of the directory is `Layout`'s row of the same name, which leaves this folder out.
  static let writingModesParsing = WPTRow(
    name: "wpt css-writing-modes", directory: "css/css-writing-modes/parsing",
    spec: "css-writing-modes-4"
  ) {
    ComputedStylePageTests.files(in: "css/css-writing-modes/parsing")
  }
}
