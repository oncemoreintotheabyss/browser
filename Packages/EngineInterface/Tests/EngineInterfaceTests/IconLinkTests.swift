import EngineInterface
import Foundation
import Testing

/// Which of a document's icons an engine tries first.
struct IconLinkTests {
  let page = URL(string: "https://example.com/docs/page.html")!

  private func link(_ path: String, rel: String = "icon", sizes: String? = nil) -> IconLink {
    IconLink(url: URL(string: path, relativeTo: page)!.absoluteURL, rel: rel, sizes: sizes)
  }

  @Test
  func `sizes are read from the sizes attribute`() {
    #expect(link("/a.png", sizes: "16x16 32X32").pixelSizes == [16, 32])
    #expect(link("/a.png", sizes: "any").pixelSizes.isEmpty)
    #expect(link("/a.png").pixelSizes.isEmpty)
  }

  @Test
  func `the smallest icon at least the wanted size comes first`() {
    let links = [
      link("/16.png", sizes: "16x16"),
      link("/192.png", sizes: "192x192"),
      link("/64.png", sizes: "64x64"),
    ]

    let ranked = IconLink.ranked(links, pixelSize: 48, pageURL: page)

    #expect(ranked.map { $0.path() } == ["/64.png", "/192.png", "/16.png", "/favicon.ico"])
  }

  @Test
  func `icons without sizes come after sized ones, then the site's favicon`() {
    let links = [
      link("/plain.ico"),
      link("/touch.png", rel: "apple-touch-icon"),
      link("/32.png", sizes: "32x32"),
    ]

    let ranked = IconLink.ranked(links, pixelSize: 64, pageURL: page)

    #expect(ranked.map { $0.path() } == ["/touch.png", "/32.png", "/plain.ico", "/favicon.ico"])
  }

  @Test
  func `vector icons are left out, since they cannot be decoded as images yet`() {
    let links = [link("/icon.svg", sizes: "any"), link("/a.png")]

    let ranked = IconLink.ranked(links, pixelSize: 64, pageURL: page)

    #expect(ranked.map { $0.path() } == ["/a.png", "/favicon.ico"])
  }

  @Test
  func `an engine that draws vector icons gets them first, as they fit any size`() {
    let links = [link("/64.png", sizes: "64x64"), link("/icon.svg", sizes: "any")]

    let ranked = IconLink.ranked(links, pixelSize: 64, pageURL: page, includesVector: true)

    #expect(ranked.map { $0.path() } == ["/icon.svg", "/64.png", "/favicon.ico"])
    #expect(link("/icon.svg").isVector)
    #expect(!link("/64.png").isVector)
    #expect(
      IconLink(url: URL(string: "data:image/svg+xml,%3Csvg%3E")!, rel: "icon", sizes: nil).isVector)
  }

  @Test
  func `the favicon fallback is not listed twice`() {
    let ranked = IconLink.ranked([link("/favicon.ico")], pixelSize: 64, pageURL: page)

    #expect(ranked.map { $0.path() } == ["/favicon.ico"])
  }

  @Test
  func `only rel values naming an icon count`() {
    #expect(IconLink.isIconRel("shortcut icon"))
    #expect(IconLink.isIconRel("ICON"))
    #expect(IconLink.isIconRel("apple-touch-icon-precomposed"))
    #expect(!IconLink.isIconRel("stylesheet"))
    #expect(!IconLink.isIconRel("mask-icon"))
  }

  private let files = [
    IconLink(url: URL(filePath: "/docs/a.png"), rel: "icon", sizes: nil),
    IconLink(url: URL(filePath: "/docs/a.svg"), rel: "icon", sizes: nil),
  ]

  @Test(arguments: [
    "https://example.com/page.html", "data:text/html,page", "blob:null/0b9d", "about:blank",
  ])
  func `a file is no icon of a page that is not one`(address: String) throws {
    let page = try #require(URL(string: address))

    let ranked = IconLink.ranked(files, pixelSize: 64, pageURL: page, includesVector: true)

    #expect(!ranked.contains { $0.isFileURL })
  }

  @Test
  func `a file is a local page's icon`() {
    let page = URL(filePath: "/docs/page.html")

    let ranked = IconLink.ranked(files, pixelSize: 64, pageURL: page, includesVector: true)

    #expect(ranked.map { $0.path() } == ["/docs/a.svg", "/docs/a.png", "/favicon.ico"])
  }
}
