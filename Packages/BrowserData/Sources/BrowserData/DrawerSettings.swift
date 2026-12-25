/// The choices a person makes about the browser window's drawers: which tab
/// layouts and page actions they offer, and how they are drawn.
///
/// Layouts and actions are named by the identifiers the interface gives
/// them, and the settings keep the hidden ones, so a layout or action added
/// later is shown until it is turned off.
public struct DrawerSettings: Codable, Equatable, Sendable {
  private enum CodingKeys: String, CodingKey {
    case currentThumbnails
    case dimsOtherTabs
    case hiddenPageActions
    case hiddenTabLayouts
    case lastUsed
    case otherThumbnails
    case selectedActionColoring
    case unselectedActionColoring
  }

  /// The tab layouts the tabs drawer does not offer.
  public var hiddenTabLayouts: Set<String>

  /// How the selected tab's snapshot and site icon are drawn.
  public var currentThumbnails: ThumbnailStyle

  /// How the other tabs' snapshots and site icons are drawn.
  public var otherThumbnails: ThumbnailStyle

  /// Whether tabs other than the selected one are dimmed.
  public var dimsOtherTabs: Bool

  /// The page actions the actions drawer does not show.
  public var hiddenPageActions: Set<String>

  /// The color of actions that are off.
  public var unselectedActionColoring: ActionColoring

  /// The color of actions that are on.
  public var selectedActionColoring: ActionColoring

  /// How the drawers were last left in any window, for a new window to
  /// start with, or `nil` until they have been changed. Not a choice made
  /// in Settings.
  public var lastUsed: SavedDrawers?

  /// Everything shown, in color, with the other tabs dimmed.
  public init(
    hiddenTabLayouts: Set<String> = [],
    currentThumbnails: ThumbnailStyle = .color,
    otherThumbnails: ThumbnailStyle = .color,
    dimsOtherTabs: Bool = true,
    hiddenPageActions: Set<String> = [],
    unselectedActionColoring: ActionColoring = .color,
    selectedActionColoring: ActionColoring = .color,
    lastUsed: SavedDrawers? = nil
  ) {
    self.hiddenTabLayouts = hiddenTabLayouts
    self.currentThumbnails = currentThumbnails
    self.otherThumbnails = otherThumbnails
    self.dimsOtherTabs = dimsOtherTabs
    self.hiddenPageActions = hiddenPageActions
    self.unselectedActionColoring = unselectedActionColoring
    self.selectedActionColoring = selectedActionColoring
    self.lastUsed = lastUsed
  }

  /// Reads settings saved by any version: a setting missing from what was
  /// saved takes its default.
  public init(from decoder: any Decoder) throws {
    let defaults = DrawerSettings()
    let container = try decoder.container(keyedBy: CodingKeys.self)
    hiddenTabLayouts =
      try container.decodeIfPresent(Set<String>.self, forKey: .hiddenTabLayouts)
      ?? defaults.hiddenTabLayouts
    currentThumbnails =
      try container.decodeIfPresent(ThumbnailStyle.self, forKey: .currentThumbnails)
      ?? defaults.currentThumbnails
    otherThumbnails =
      try container.decodeIfPresent(ThumbnailStyle.self, forKey: .otherThumbnails)
      ?? defaults.otherThumbnails
    dimsOtherTabs =
      try container.decodeIfPresent(Bool.self, forKey: .dimsOtherTabs) ?? defaults.dimsOtherTabs
    hiddenPageActions =
      try container.decodeIfPresent(Set<String>.self, forKey: .hiddenPageActions)
      ?? defaults.hiddenPageActions
    unselectedActionColoring =
      try container.decodeIfPresent(ActionColoring.self, forKey: .unselectedActionColoring)
      ?? defaults.unselectedActionColoring
    selectedActionColoring =
      try container.decodeIfPresent(ActionColoring.self, forKey: .selectedActionColoring)
      ?? defaults.selectedActionColoring
    lastUsed = try container.decodeIfPresent(SavedDrawers.self, forKey: .lastUsed)
  }
}
