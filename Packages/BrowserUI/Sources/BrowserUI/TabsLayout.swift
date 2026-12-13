import Foundation

/// How the tabs drawer shows each tab, from densest to roomiest. The raw
/// value names the layout in the saved settings, so it never changes.
enum TabsLayout: String, CaseIterable, Identifiable, Sendable {
  case compactIcon
  case largeIcon
  case iconAndTitle
  case portrait
  case portraitWithTitle
  case landscape
  case landscapeWithTitle

  var id: Self { self }

  /// The layout's name, on its switcher button.
  var title: String {
    switch self {
    case .compactIcon: "Small Icons"
    case .iconAndTitle: "Icons and Titles"
    case .landscape: "Landscape Snapshots"
    case .landscapeWithTitle: "Landscape Snapshots and Titles"
    case .largeIcon: "Large Icons"
    case .portrait: "Portrait Snapshots"
    case .portraitWithTitle: "Portrait Snapshots and Titles"
    }
  }

  /// The layout's name in Settings.
  var settingsTitle: String {
    switch self {
    case .compactIcon: "Compact favicons"
    case .iconAndTitle: "Icon and title"
    case .landscape: "Landscape thumbnail"
    case .landscapeWithTitle: "Landscape thumbnail and title"
    case .largeIcon: "Medium favicons"
    case .portrait: "Portrait thumbnail"
    case .portraitWithTitle: "Portrait thumbnail and title"
    }
  }

  /// The layouts the drawer offers. Those that show page snapshots wait
  /// until pages can be snapshotted (issue 1058).
  static let offered = allCases.filter { !$0.showsSnapshots }

  /// Whether the layout shows a snapshot of each tab's page.
  var showsSnapshots: Bool {
    switch self {
    case .compactIcon, .iconAndTitle, .largeIcon: false
    case .landscape, .landscapeWithTitle, .portrait, .portraitWithTitle: true
    }
  }

  /// The switcher's symbol for this layout.
  var symbol: String {
    switch self {
    case .compactIcon: "square.grid.3x3"
    case .iconAndTitle: "list.bullet"
    case .landscape: "rectangle"
    case .landscapeWithTitle: "rectangle.bottomthird.inset.filled"
    case .largeIcon: "square.grid.2x2"
    case .portrait: "rectangle.portrait"
    case .portraitWithTitle: "rectangle.portrait.bottomthird.inset.filled"
    }
  }

  /// The drawer's width in this layout.
  var drawerWidth: CGFloat {
    switch self {
    case .compactIcon: 48
    case .iconAndTitle: 220
    case .landscape: 220
    case .landscapeWithTitle: 220
    case .largeIcon: 72
    case .portrait: 150
    case .portraitWithTitle: 150
    }
  }

  /// The space between one tab and the next.
  var spacing: CGFloat {
    switch self {
    case .compactIcon: 2
    case .iconAndTitle: 2
    case .landscape: 10
    case .landscapeWithTitle: 12
    case .largeIcon: 8
    case .portrait: 10
    case .portraitWithTitle: 12
    }
  }
}
