import SwiftUI

/// Something to do with the current page, in the actions drawer and the Page
/// menu. Each is on or off; its symbol fills in when it is on.
/// ``PageActions`` does them: Bookmark bookmarks the page, Like and Read
/// Later keep it in lists of their own, Flag covers it (``PageCoverView``),
/// and Reader Mode lays its article over it (``TabReader``). What Archive
/// Offline does is still to come, so for now it only switches. The raw value
/// names the action in what is saved, so it never changes.
enum PageAction: String, CaseIterable, Identifiable, Sendable {
  case bookmark
  case favorite
  case flag
  case readLater
  case readerMode
  case saveOffline

  /// The actions drawer's groups, top to bottom.
  static let groups: [[Self]] = [
    [.favorite, .readLater, .bookmark, .saveOffline],
    [.readerMode, .flag],
  ]

  var id: Self { self }

  var symbol: String {
    switch self {
    case .bookmark: "bookmark"
    case .favorite: "heart"
    case .flag: "flag"
    case .readLater: "bell"
    case .readerMode: "doc.plaintext"
    case .saveOffline: "archivebox"
    }
  }

  var filledSymbol: String { symbol + ".fill" }

  /// The action's name, on its button.
  var title: String {
    switch self {
    case .bookmark: "Bookmark"
    case .favorite: "Like"
    case .flag: "Flag"
    case .readLater: "Read Later"
    case .readerMode: "Reader Mode"
    case .saveOffline: "Archive Offline"
    }
  }

  /// The action's name in Settings.
  var settingsTitle: String {
    switch self {
    case .bookmark: "Bookmark"
    case .favorite: "Like"
    case .flag: "Flag"
    case .readLater: "Read later"
    case .readerMode: "Reader mode"
    case .saveOffline: "Archive offline"
    }
  }

  /// The color the symbol is drawn in; `nil` keeps the symbol's own.
  var color: Color? {
    switch self {
    case .bookmark: Color(red: 0.0, green: 0.45, blue: 0.2)
    // The system's pink is close to red; this one is clearly pink.
    case .favorite: Color(red: 1.0, green: 0.42, blue: 0.72)
    case .flag: .red
    case .readLater: Color(red: 0.8, green: 0.6, blue: 0.0)
    case .readerMode: nil
    case .saveOffline: .blue
    }
  }
}
