/// What color the actions drawer draws its symbols in.
public enum ActionColoring: String, CaseIterable, Codable, Sendable {
  /// Each action's own color.
  case color
  /// The system's accent color.
  case system
  /// Black in light mode, white in dark.
  case blackAndWhite
}
