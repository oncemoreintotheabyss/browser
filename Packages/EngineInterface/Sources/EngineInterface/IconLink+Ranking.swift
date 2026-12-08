public import Foundation

extension IconLink {
  /// The addresses to try, best first, for an icon `pixelSize` pixels wide:
  /// sized icons at least that big, smallest first; then smaller sized
  /// icons, largest first; then icons that give no size, in document order;
  /// then the site's `/favicon.ico`. Vector icons are left out, since they
  /// cannot be decoded as images yet. Each address appears once.
  public static func ranked(_ links: [IconLink], pixelSize: Int, pageURL: URL) -> [URL] {
    let usable = links.filter { !$0.isVector }
    let sized = usable.compactMap { link in
      link.rankingSize(for: pixelSize).map { (link: link, size: $0) }
    }
    let large = sized.filter { $0.size >= pixelSize }.sorted { $0.size < $1.size }
    let small = sized.filter { $0.size < pixelSize }.sorted { $0.size > $1.size }
    let unsized = usable.filter { $0.rankingSize(for: pixelSize) == nil }

    let candidates = (large + small).map(\.link.url) + unsized.map(\.url)
    let fallback = URL(string: "/favicon.ico", relativeTo: pageURL)?.absoluteURL
    return unique(candidates + [fallback].compactMap(\.self))
  }

  private static func unique(_ urls: [URL]) -> [URL] {
    var seen: Set<URL> = []
    return urls.filter { seen.insert($0).inserted }
  }
}
