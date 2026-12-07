import BrowserData
import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// Site icons decoded for display and kept per site.
@MainActor
struct SiteIconsTests {
  let page = URL(string: "https://www.swift.org/documentation/")!
  let otherPage = URL(string: "https://www.swift.org/blog/")!

  @Test
  func `an icon is decoded no larger than the size asked for`() throws {
    let image = try #require(
      SiteIconDecoder.image(from: try SiteIconFixture.data(), maxPixelSize: 32))

    #expect(image.width == 32)
  }

  @Test
  func `bytes that are not an image decode to nothing`() {
    #expect(SiteIconDecoder.image(from: Data("<html>".utf8), maxPixelSize: 32) == nil)
  }

  @Test
  func `a kept icon is shown for every page of its site and saved`() async throws {
    let store = InMemoryBrowserDataStore()
    let icons = SiteIcons(store: store)
    let icon = PageIcon(
      url: URL(string: "https://www.swift.org/favicon.ico")!, data: try SiteIconFixture.data())

    await icons.keep(icon, forPageAt: page, saving: true)

    #expect(icons.image(forPageAt: otherPage) != nil)
    #expect(try await store.icon(forPageAt: otherPage) == icon.data)
  }

  @Test
  func `an icon kept without saving is shown but not stored`() async throws {
    let store = InMemoryBrowserDataStore()
    let icons = SiteIcons(store: store)
    let icon = PageIcon(
      url: URL(string: "https://www.swift.org/favicon.ico")!, data: try SiteIconFixture.data())

    await icons.keep(icon, forPageAt: page, saving: false)

    #expect(icons.image(forPageAt: page) != nil)
    let stored = try await store.icon(forPageAt: page)
    #expect(stored == nil)
  }

  @Test
  func `a stored icon is loaded for a site not seen since launch`() async throws {
    let store = InMemoryBrowserDataStore()
    try await store.saveIcon(try SiteIconFixture.data(), forPageAt: page)
    let icons = SiteIcons(store: store)
    #expect(icons.image(forPageAt: otherPage) == nil)

    await icons.load(forPageAt: otherPage)

    #expect(icons.image(forPageAt: otherPage) != nil)
  }
}
