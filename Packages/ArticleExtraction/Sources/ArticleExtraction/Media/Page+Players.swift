import DOM
import HTMLElements
import WebURL

extension Page {
  /// Gives every player in `article` its address: some wait for a script, as pictures do.
  mutating func restorePlayers(in article: NodeID) {
    for element in elements(namedOneOf: ["audio", "iframe", "video"], in: article)
    where tree.dom.attribute("src", of: element)?.nonEmptyText == nil {
      if let address = tree.dom.attribute("data-src", of: element)?.nonEmptyText {
        _ = try? tree.dom.setAttribute("src", address, on: element)
      }
    }
  }

  /// Takes out of `article` every embedded page but the players of video sites: the rest are
  /// advertisements, counters, and boxes that need their site's script.
  mutating func removeEmbedsThatAreNoPlayers(in article: NodeID) {
    for element in elements(namedOneOf: ["embed", "iframe", "object"], in: article)
    where !isPlayer(element) {
      tree.dom.remove(element)
    }
    for element in elements(namedOneOf: ["canvas"], in: article) { tree.dom.remove(element) }
  }

  private func isPlayer(_ element: NodeID) -> Bool {
    let addresses = ["data", "src"].compactMap { tree.dom.attribute($0, of: element) }
    // An `object` can hold the player's `embed` or its address in a `param`.
    let inner = tree.dom.descendants(of: element).flatMap { node in
      ["src", "value"].compactMap { tree.dom.attribute($0, of: node) }
    }
    let base = tree.dom.baseURL(of: document)
    return (addresses + inner).contains { address in
      WebURL(address, base: base)?.isOnPlayerSite ?? false
    }
  }
}

extension WebURL {
  /// Whether this is an address on a site whose embedded pages are video players.
  fileprivate var isOnPlayerSite: Bool {
    guard let host = host?.serialized else { return false }
    return playerSites.contains { host == $0 || host.hasSuffix(".\($0)") }
  }
}

/// Dailymotion, Vimeo, and YouTube are on the test pages; the others are known for the same.
private let playerSites = [
  "archive.org", "dailymotion.com", "ted.com", "twitch.tv", "vimeo.com",
  "youtube-nocookie.com", "youtube.com",
]
