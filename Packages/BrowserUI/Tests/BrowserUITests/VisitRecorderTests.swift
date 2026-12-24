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
  mutating func `a local file is a visit`() {
    let file = URL(filePath: "/tmp/page.html")

    #expect(recorder.change(for: loaded(file, title: "Page")) == .visit(url: file, title: "Page"))
  }

  @Test(
    arguments: ["about:blank", "blob:https://example.com/1", "data:text/html,hello"])
  func `an address that is not a place to go back to is not a visit`(address: String) throws {
    var recorder = VisitRecorder()
    let url = try #require(URL(string: address))

    #expect(recorder.change(for: loaded(url)) == nil)
  }

  @Test
  mutating func `a blank tab is not a visit`() {
    #expect(recorder.change(for: loaded(nil)) == nil)
  }

  @Test
  func `a restored tab's page loading again is not a visit`() {
    var recorder = VisitRecorder(restoredURL: swift)

    #expect(recorder.change(for: loaded(swift, title: "Swift")) == .title("Swift", url: swift))
  }
}
