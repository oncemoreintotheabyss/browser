import DOM
import WebURL

extension ReaderDocument {
  /// Puts a link to the video in the place of every embedded player, which would need its
  /// site's scripts. One that does not say where its video is goes.
  mutating func linkPlayers(in content: NodeID) {
    let names: Set<String> = ["embed", "iframe", "object"]
    for player in elements(named: names, in: content) {
      // An `object` can hold an `embed` of the same video, which went with it.
      guard tree.dom.ancestors(of: player).contains(content) else { continue }
      guard let address = address(of: player) else {
        tree.dom.remove(player)
        continue
      }
      let video = VideoAddress(ofPlayerAt: address)
      let title = tree.dom.attribute("title", of: player)?.trimmed
      let link = makeElement("a", text: title ?? "Video on \(video.site)")
      set("class", to: "player", on: link)
      set("href", to: video.url.serialized, on: link)
      replace(player, with: link)
    }
  }

  /// The player's address: its own, or for an `object`, the one in a `param` or an element
  /// inside it.
  private func address(of player: NodeID) -> WebURL? {
    let inside = tree.dom.descendants(of: player).filter { node in
      guard tree.dom.localName(of: node) == "param" else { return true }
      return tree.dom.attribute("name", of: node)?.lowercased() == "movie"
    }
    return ([player] + inside).lazy
      .flatMap { node in ["src", "data", "value"].map { (node, $0) } }
      .compactMap { tree.dom.attribute($0.1, of: $0.0) }
      .compactMap { WebURL($0) }
      .first { ["http", "https"].contains($0.scheme) }
  }
}

extension String {
  /// Without the whitespace around it, or nil when there is nothing else.
  fileprivate var trimmed: String? {
    let words = split(whereSeparator: \.isWhitespace).joined(separator: " ")
    return words.isEmpty ? nil : words
  }
}
