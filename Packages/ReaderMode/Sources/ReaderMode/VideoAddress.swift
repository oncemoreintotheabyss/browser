import WebURL

/// Where the video in an embedded player can be watched: its ordinary page on YouTube and
/// Vimeo, and the player itself on other sites.
struct VideoAddress {
  let url: WebURL

  init(ofPlayerAt player: WebURL) {
    url = Self.ordinaryPage(ofPlayerAt: player) ?? player
  }

  /// The name of the site, such as `youtube.com`.
  var site: String { Self.site(of: url) }

  private static func site(of url: WebURL) -> String {
    let host = url.host?.serialized ?? ""
    return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
  }

  private static func ordinaryPage(ofPlayerAt player: WebURL) -> WebURL? {
    let path = player.path.serialized.split(separator: "/").map(String.init)
    switch (site(of: player), path.first, path.dropFirst().first) {
    case ("youtube.com", "embed", "videoseries"), ("youtube-nocookie.com", "embed", "videoseries"):
      return list(in: player).flatMap { WebURL("https://www.youtube.com/playlist?list=\($0)") }
    case ("youtube.com", "embed", let video?), ("youtube-nocookie.com", "embed", let video?),
      ("youtube.com", "v", let video?), ("youtube-nocookie.com", "v", let video?):
      return WebURL("https://www.youtube.com/watch?v=\(video)")
    case ("player.vimeo.com", "video", let video?):
      return WebURL("https://vimeo.com/\(video)")
    default:
      return nil
    }
  }

  private static func list(in player: WebURL) -> String? {
    player.query?.split(separator: "&")
      .first { $0.hasPrefix("list=") }
      .map { String($0.dropFirst("list=".count)) }
  }
}
