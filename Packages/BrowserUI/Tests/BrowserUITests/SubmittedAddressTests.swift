import Foundation
import Testing

@testable import BrowserUI

/// What the address bar does once an address is submitted: it lets go of
/// the focus, and shows the new address while the page is still loading.
@MainActor
struct SubmittedAddressTests {
  let page = FakePage()
  let viewModel: BrowserTabViewModel
  let first = URL(string: "https://example.com/first")!
  let second = URL(string: "https://example.com/second")!

  init() {
    viewModel = BrowserTabViewModel(engine: FakeEngine(), page: page, searchProvider: .example)
    page.showsURLWhenFinished = true
  }

  @Test
  func `submitting an address asks the address bar to let go of the focus`() {
    viewModel.addressText = "example.com"

    viewModel.submitAddress()

    #expect(viewModel.isAddressBarLeaveRequested)
  }

  @Test
  func `a click elsewhere asks the address bar to let go of the focus`() {
    viewModel.leaveAddressBar()

    #expect(viewModel.isAddressBarLeaveRequested)
  }

  @Test
  func `submitting nothing keeps the focus in the address bar`() {
    viewModel.addressText = "   "

    viewModel.submitAddress()

    #expect(!viewModel.isAddressBarLeaveRequested)
  }

  @Test
  func `the new address shows as soon as its load starts`() {
    viewModel.load(first)
    page.finishLoading(title: "First")

    viewModel.load(second)

    #expect(page.currentURL == first)
    #expect(viewModel.addressText == second.absoluteString)
  }

  @Test
  func `stopping the load puts the old address back`() {
    viewModel.load(first)
    page.finishLoading(title: "First")
    viewModel.load(second)

    viewModel.stopLoading()

    #expect(viewModel.addressText == first.absoluteString)
  }

  @Test
  func `once the load ends the address bar follows the page again`() async {
    viewModel.load(first)
    page.finishLoading(title: "First")
    viewModel.load(second)
    page.finishLoading(title: "Second")
    page.showsURLWhenFinished = false

    let third = URL(string: "https://example.com/third")!
    page.load(third)

    #expect(await eventually { viewModel.addressText == third.absoluteString })
  }
}
