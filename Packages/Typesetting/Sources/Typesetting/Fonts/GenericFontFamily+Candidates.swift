extension GenericFontFamily {
  /// The family used when a request names nothing that is installed. CSS
  /// leaves the choice to the user agent; this is Safari's.
  static let defaultFamilyNames = GenericFontFamily.serif.candidateFamilyNames

  /// The installed families that may stand for this generic family, most
  /// wanted first. The first one that is installed is used.
  ///
  /// `serif`, `sans-serif`, `monospace`, `cursive`, and `fantasy` are
  /// Safari's defaults, so that a page drawn here and in WebKit starts from
  /// the same faces. The `ui-` families and `system-ui` should be the
  /// system's San Francisco and New York faces, but those have private
  /// names that a display list cannot carry yet (see `AGENT.md`), so they
  /// stand in with the nearest public family.
  var candidateFamilyNames: [String] {
    switch self {
    case .cursive: ["Apple Chancery", "Snell Roundhand"]
    case .emoji: ["Apple Color Emoji"]
    case .fantasy: ["Papyrus"]
    case .math: ["STIX Two Math", "Times New Roman"]
    case .monospace: ["Courier", "Courier New", "Menlo"]
    case .sansSerif: ["Helvetica", "Helvetica Neue", "Arial"]
    case .serif: ["Times", "Times New Roman"]
    case .systemUI: ["Helvetica Neue", "Helvetica"]
    case .uiMonospace: ["Menlo", "Courier"]
    case .uiRounded: ["Arial Rounded MT Bold", "Helvetica Neue", "Helvetica"]
    case .uiSansSerif: ["Helvetica Neue", "Helvetica"]
    case .uiSerif: ["Times New Roman", "Times"]
    }
  }
}
