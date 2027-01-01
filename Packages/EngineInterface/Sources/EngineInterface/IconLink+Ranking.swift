public import Foundation

extension IconLink {
  /// The addresses to try, best first, for an icon `pixelSize` pixels wide:
  /// sized icons at least that big, smallest first; then smaller sized
  /// icons, largest first; then icons that give no size, in document order;
  /// then the site's `/favicon.ico`. Vector icons come first when
  /// `includesVector` (an engine that can draw them), since they fit any
  /// size, and are left out otherwise. Each address appears once.
  ///
  /// A `file:` icon is only for a `file:` page: a web page may not have a file of the
  /// reader's. Engines fetch icons outside the page, where nothing else says so.
  public static func ranked(
    _ links: [IconLink], pixelSize: Int, pageURL: URL, includesVector: Bool = false
  ) -> [URL] {
    let links = links.filter { pageURL.isFileURL || !$0.url.isFileURL }
    let vectors = includesVector ? links.filter(\.isVector).map(\.url) : []
    let usable = links.filter { !$0.isVector }
    let sized = usable.compactMap { link in
      link.rankingSize(for: pixelSize).map { (link: link, size: $0) }
    }
    let large = sized.filter { $0.size >= pixelSize }.sorted { $0.size < $1.size }
    let small = sized.filter { $0.size < pixelSize }.sorted { $0.size > $1.size }
    let unsized = usable.filter { $0.rankingSize(for: pixelSize) == nil }

    let candidates = (large + small).map(\.link.url) + unsized.map(\.url)
    let fallback = URL(string: "/favicon.ico", relativeTo: pageURL)?.absoluteURL
    return unique(vectors + candidates + [fallback].compactMap(\.self))
  }

  private static func unique(_ urls: [URL]) -> [URL] {
    var seen: Set<URL> = []
    return urls.filter { seen.insert($0).inserted }
  }
}
