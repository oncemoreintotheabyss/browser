import SwiftUI

/// Something to do with the current page, in the actions drawer. Each is on
/// or off; its symbol fills in when it is on. What each one does is still
/// to come: for now they only switch.
enum PageAction: String, CaseIterable, Identifiable, Sendable {
  case bookmark = "Bookmark"
  case favorite = "Like"
  case flag = "Flag"
  case readLater = "Read Later"
  case readerMode = "Reader Mode"
  case saveOffline = "Archive Offline"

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
