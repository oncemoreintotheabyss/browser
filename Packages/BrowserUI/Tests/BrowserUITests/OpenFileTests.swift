import Foundation
import Testing

@testable import BrowserUI

/// File › Open File… and dropping a file on a window: the file opens in the selected tab.
@MainActor
struct OpenFileTests {
  let viewModel = BrowserWindowViewModel(engines: [FakeEngine()], searchProvider: .example)

  /// `Tests/Fixtures/local-page.html`.
  static let page = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures/local-page.html")

  @Test
  func `choosing a file asks for one`() {
    viewModel.chooseFile()

    #expect(viewModel.isChoosingFile)
  }

  @Test
  func `a file opens in the selected tab`() throws {
    let tab = try #require(viewModel.openTab())

    viewModel.openFile(Self.page)

    #expect(viewModel.tabs.map(\.id) == [tab.id])
    #expect(tab.addressText == Self.page.absoluteString)
  }

  @Test
  func `a file dropped on a tab's address bar opens in that tab`() throws {
    let tab = try #require(viewModel.openTab())
    tab.addressText = "typed"

    tab.openFile(Self.page)

    #expect(tab.addressText == Self.page.absoluteString)
  }

  @Test
  func `a file opens in a new tab when the window has none`() throws {
    viewModel.openFile(Self.page)

    let tab = try #require(viewModel.selectedTab)
    #expect(tab.addressText == Self.page.absoluteString)
  }
}
