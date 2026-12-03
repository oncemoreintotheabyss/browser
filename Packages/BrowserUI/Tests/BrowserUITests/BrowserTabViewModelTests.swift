import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

@MainActor
struct BrowserTabViewModelTests {
  let page = FakePage()
  let viewModel: BrowserTabViewModel

  init() {
    viewModel = BrowserTabViewModel(engineName: "Fake", page: page)
  }

  @Test
  func `a tab made from an engine gets that engine's name and a new page`() {
    let viewModel = BrowserTabViewModel(engine: FakeEngine())

    #expect(viewModel.engineName == "Fake")
    #expect(viewModel.addressText.isEmpty)
  }

  @Test
  func `submitting a bare host loads it over HTTPS`() {
    viewModel.addressText = "example.com"
    viewModel.submitAddress()

    #expect(page.currentURL?.absoluteString == "https://example.com")
    #expect(viewModel.addressText == "https://example.com")
  }

  @Test
  func `submitting text that is not an address loads nothing and keeps the text`() {
    viewModel.addressText = "two words"
    viewModel.submitAddress()

    #expect(page.currentURL == nil)
    #expect(viewModel.addressText == "two words")
  }

  @Test
  func `the address follows the page when nothing is being typed`() throws {
    viewModel.load(try #require(URL(string: "https://example.com/first")))
    #expect(viewModel.addressText == "https://example.com/first")

    page.load(try #require(URL(string: "https://example.com/second")))
    #expect(viewModel.addressText == "https://example.com/second")
  }

  @Test
  func `typed text survives the page navigating until it is discarded`() throws {
    viewModel.load(try #require(URL(string: "https://example.com/first")))
    viewModel.addressText = "exam"

    page.load(try #require(URL(string: "https://example.com/second")))
    #expect(viewModel.addressText == "exam")

    viewModel.discardTypedAddress()
    #expect(viewModel.addressText == "https://example.com/second")
  }

  @Test
  func `the title is the page title, then the host, then a placeholder`() throws {
    #expect(viewModel.title == "New Tab")

    viewModel.load(try #require(URL(string: "https://example.com/first")))
    #expect(viewModel.title == "example.com")

    page.finishLoading(title: "Example Domain")
    #expect(viewModel.title == "Example Domain")
  }

  @Test
  func `back and forward are available only when the page has somewhere to go`() throws {
    #expect(!viewModel.canGoBack)
    #expect(!viewModel.canGoForward)

    viewModel.load(try #require(URL(string: "https://example.com/first")))
    viewModel.load(try #require(URL(string: "https://example.com/second")))
    #expect(viewModel.canGoBack)
    #expect(!viewModel.canGoForward)

    viewModel.goBack()
    #expect(viewModel.addressText == "https://example.com/first")
    #expect(!viewModel.canGoBack)
    #expect(viewModel.canGoForward)

    viewModel.goForward()
    #expect(viewModel.addressText == "https://example.com/second")
  }

  @Test
  func `going back discards typed text`() throws {
    viewModel.load(try #require(URL(string: "https://example.com/first")))
    viewModel.load(try #require(URL(string: "https://example.com/second")))
    viewModel.addressText = "exam"

    viewModel.goBack()

    #expect(viewModel.addressText == "https://example.com/first")
  }

  @Test
  func `the reload button stops a load in progress and reloads otherwise`() throws {
    viewModel.load(try #require(URL(string: "https://example.com/")))
    #expect(viewModel.isLoading)

    viewModel.reloadOrStop()
    #expect(!viewModel.isLoading)
    #expect(page.reloadCount == 0)

    viewModel.reloadOrStop()
    #expect(viewModel.isLoading)
    #expect(page.reloadCount == 1)
  }

  @Test
  func `progress follows the page`() throws {
    #expect(viewModel.progress == 0.0)

    viewModel.load(try #require(URL(string: "https://example.com/")))
    #expect(viewModel.progress == 0.1)

    page.finishLoading(title: "Example Domain")
    #expect(viewModel.progress == 1.0)
  }
}
