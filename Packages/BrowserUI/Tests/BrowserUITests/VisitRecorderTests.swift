import Foundation
import Testing

@testable import BrowserUI

struct VisitRecorderTests {
  let swift = URL(string: "https://www.swift.org/")!
  let example = URL(string: "https://example.com/")!
  var recorder = VisitRecorder()

  private func loaded(_ url: URL?, title: String = "", hasFailed: Bool = false) -> PageSnapshot {
    PageSnapshot(url: url, title: title, isLoading: false, hasFailed: hasFailed)
  }

  private func loading(_ url: URL?) -> PageSnapshot {
    PageSnapshot(url: url, title: "", isLoading: true, hasFailed: false)
  }

  @Test
  mutating func `a page that finishes loading is a visit`() {
    #expect(recorder.change(for: loading(swift)) == nil)
    #expect(
      recorder.change(for: loaded(swift, title: "Swift")) == .visit(url: swift, title: "Swift"))
  }

  @Test
  mutating func `a failed load is not a visit`() {
    #expect(recorder.change(for: loaded(swift, hasFailed: true)) == nil)
  }

  @Test
  mutating func `reloading the same address is not another visit`() {
    _ = recorder.change(for: loaded(swift, title: "Swift"))

    #expect(recorder.change(for: loading(swift)) == nil)
    #expect(recorder.change(for: loaded(swift, title: "Swift")) == nil)
  }

  @Test
  mutating func `going back to the previous page is a visit`() {
    _ = recorder.change(for: loaded(swift))
    _ = recorder.change(for: loaded(example))

    #expect(recorder.change(for: loaded(swift)) == .visit(url: swift, title: ""))
  }

  @Test
  mutating func `a title that arrives after the visit updates it once`() {
    _ = recorder.change(for: loaded(swift))

    #expect(recorder.change(for: loaded(swift, title: "Swift")) == .title("Swift", url: swift))
    #expect(recorder.change(for: loaded(swift, title: "Swift")) == nil)
  }

  @Test
  mutating func `only web addresses are recorded`() throws {
    let blank = try #require(URL(string: "about:blank"))
    let file = try #require(URL(string: "file:///tmp/page.html"))

    #expect(recorder.change(for: loaded(blank)) == nil)
    #expect(recorder.change(for: loaded(file)) == nil)
    #expect(recorder.change(for: loaded(nil)) == nil)
  }

  @Test
  func `a restored tab's page loading again is not a visit`() {
    var recorder = VisitRecorder(restoredURL: swift)

    #expect(recorder.change(for: loaded(swift, title: "Swift")) == .title("Swift", url: swift))
  }
}
