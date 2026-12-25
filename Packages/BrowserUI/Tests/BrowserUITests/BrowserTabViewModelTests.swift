import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

@MainActor
struct BrowserTabViewModelTests {
  let page = FakePage()
  let viewModel: BrowserTabViewModel

  init() {
    viewModel = BrowserTabViewModel(engine: FakeEngine(), page: page, searchProvider: .example)
  }

  @Test
  func `every tab has its own identity`() {
    let other = BrowserTabViewModel(engine: FakeEngine(), searchProvider: .example)

    #expect(viewModel.id != other.id)
  }

  @Test
  func `switching engines shows the same address with a page from the new engine`() throws {
    let id = viewModel.id
    viewModel.load(try #require(URL(string: "https://example.com/first")))
    viewModel.load(try #require(URL(string: "https://example.com/second")))
    #expect(viewModel.canGoBack)

    viewModel.switchEngine(to: HelloEngine())

    #expect(viewModel.id == id)
    #expect(viewModel.engineName == "Hello")
    #expect(viewModel.addressText == "https://example.com/second")
    #expect(viewModel.title == "hello")
    #expect(!viewModel.canGoBack)
    #expect(!viewModel.isLoading)
  }

  @Test
  func `switching to the engine a tab already uses keeps its page`() throws {
    viewModel.load(try #require(URL(string: "https://example.com/first")))
    viewModel.load(try #require(URL(string: "https://example.com/second")))

    viewModel.switchEngine(to: FakeEngine())

    #expect(viewModel.canGoBack)
    #expect(page.currentURL?.absoluteString == "https://example.com/second")
  }

  @Test
  func `engines are told apart by identifier, not by name`() throws {
    viewModel.load(try #require(URL(string: "https://example.com/first")))
    viewModel.load(try #require(URL(string: "https://example.com/second")))

    viewModel.switchEngine(to: FakeEngine(identifier: "test.BrowserUI.OtherFakeEngine"))

    #expect(viewModel.engineIdentifier == "test.BrowserUI.OtherFakeEngine")
    #expect(!viewModel.canGoBack)
  }

  @Test
  func `the new engine's page keeps its place under the title bar`() {
    viewModel.page.topInset = 28

    viewModel.switchEngine(to: HelloEngine())

    #expect(viewModel.page.topInset == 28)
  }

  @Test
  func `switching engines on an empty tab loads nothing`() {
    viewModel.switchEngine(to: HelloEngine())

    #expect(viewModel.engineName == "Hello")
    #expect(viewModel.addressText.isEmpty)
    #expect(viewModel.title == "New Tab")
  }

  @Test
  func `a tab made from an engine gets that engine's name and a new page`() {
    let viewModel = BrowserTabViewModel(engine: FakeEngine(), searchProvider: .example)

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
  func `submitting text that is not an address searches for it with the tab's provider`() {
    viewModel.addressText = "two words"
    viewModel.submitAddress()

    #expect(page.currentURL?.absoluteString == "https://search.example/?q=two%20words")
    #expect(viewModel.addressText == "https://search.example/?q=two%20words")
  }

  @Test
  func `submitting no text loads nothing`() {
    viewModel.addressText = "  "
    viewModel.submitAddress()

    #expect(page.currentURL == nil)
    #expect(viewModel.addressText == "  ")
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
  func `a failed navigation shows its URL as the address and its host as the title`() throws {
    let url = try #require(URL(string: "https://example.invalid/page"))
    let failure = NavigationFailure(reason: .cannotFindHost, url: url, description: "No such host")
    #expect(viewModel.navigationFailure == nil)

    viewModel.load(try #require(URL(string: "https://example.com/")))
    page.finishLoading(title: "Example Domain")
    page.failLoading(with: failure)

    #expect(viewModel.navigationFailure == failure)
    #expect(viewModel.addressText == "https://example.invalid/page")
    #expect(viewModel.title == "example.invalid")
  }

  @Test
  func `a stopped navigation is not shown as a failure`() throws {
    let url = try #require(URL(string: "https://example.com/"))
    viewModel.load(url)

    page.failLoading(with: NavigationFailure(reason: .cancelled, url: url, description: ""))

    #expect(viewModel.navigationFailure == nil)
    #expect(viewModel.addressText == "https://example.com/")
  }

  @Test
  func `retrying a failed navigation loads the URL that failed`() throws {
    let url = try #require(URL(string: "https://example.invalid/page"))
    viewModel.load(try #require(URL(string: "https://example.com/")))
    page.failLoading(with: NavigationFailure(reason: .timedOut, url: url, description: ""))
    viewModel.addressText = "exam"

    viewModel.retryFailedNavigation()

    #expect(viewModel.navigationFailure == nil)
    #expect(viewModel.isLoading)
    #expect(page.currentURL == url)
    #expect(viewModel.addressText == "https://example.invalid/page")
  }

  @Test
  func `retrying a failure with no URL reloads the page`() throws {
    viewModel.load(try #require(URL(string: "https://example.com/")))
    page.failLoading(with: NavigationFailure(reason: .other, url: nil, description: "Stopped"))

    viewModel.retryFailedNavigation()

    #expect(viewModel.navigationFailure == nil)
    #expect(page.reloadCount == 1)
  }

  @Test
  func `the reload button retries a failed navigation`() throws {
    let url = try #require(URL(string: "https://example.invalid/page"))
    viewModel.load(try #require(URL(string: "https://example.com/")))
    page.failLoading(with: NavigationFailure(reason: .timedOut, url: url, description: ""))

    viewModel.reloadOrStop()

    #expect(page.currentURL == url)
    #expect(page.reloadCount == 0)
  }

  @Test
  func `reload and stop are also separate actions, for the menu bar`() throws {
    viewModel.load(try #require(URL(string: "https://example.com/")))

    viewModel.stopLoading()
    #expect(!viewModel.isLoading)

    viewModel.addressText = "exam"
    viewModel.reload()
    #expect(viewModel.isLoading)
    #expect(page.reloadCount == 1)
    #expect(viewModel.addressText == "https://example.com/")
  }

  @Test
  func `reloading from the menu bar retries a failed navigation`() throws {
    let url = try #require(URL(string: "https://example.invalid/page"))
    viewModel.load(try #require(URL(string: "https://example.com/")))
    page.failLoading(with: NavigationFailure(reason: .timedOut, url: url, description: ""))

    viewModel.reload()

    #expect(page.currentURL == url)
    #expect(page.reloadCount == 0)
  }

  @Test
  func `there is nothing to reload before anything has loaded`() throws {
    #expect(!viewModel.canReload)

    viewModel.load(try #require(URL(string: "https://example.com/")))
    #expect(viewModel.canReload)
  }

  @Test
  func `a request to focus the address bar waits until the address bar takes it`() {
    #expect(!viewModel.isAddressBarFocusRequested)

    viewModel.focusAddressBar()
    #expect(viewModel.isAddressBarFocusRequested)

    viewModel.addressBarTookFocus()
    #expect(!viewModel.isAddressBarFocusRequested)

    viewModel.focusAddressBar()
    #expect(viewModel.isAddressBarFocusRequested)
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
