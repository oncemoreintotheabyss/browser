import CoreGraphics
import Testing

@testable import WebKitEngine

/// Where a page's new view starts, told what WebKit reports as a tab is
/// left and selected again.
@MainActor
struct WebKitScrollMemoryTests {
  let memory = WebKitScrollMemory()
  let window = CGSize(width: 624, height: 632)
  let place = CGPoint(x: 0, y: 5000)

  @Test
  func `a new view goes back to where the last one was scrolled, once it has a size`() {
    memory.viewAppeared()
    #expect(memory.scrolled(to: place, in: window) == nil)

    memory.viewAppeared()
    #expect(memory.scrolled(to: .zero, in: .zero) == nil)
    #expect(memory.scrolled(to: .zero, in: window) == place)
  }

  @Test
  func `only the first report of a new view sends it back`() {
    memory.viewAppeared()
    _ = memory.scrolled(to: place, in: window)
    memory.viewAppeared()
    _ = memory.scrolled(to: .zero, in: window)

    #expect(memory.scrolled(to: place, in: window) == nil)
    #expect(memory.scrolled(to: .zero, in: window) == nil)

    memory.viewAppeared()
    #expect(memory.scrolled(to: .zero, in: window) == nil)
  }

  @Test
  func `a view that is where it was stays there`() {
    memory.viewAppeared()
    _ = memory.scrolled(to: place, in: window)
    memory.viewAppeared()

    #expect(memory.scrolled(to: place, in: window) == nil)
  }

  @Test
  func `another document's place is not gone back to`() {
    memory.viewAppeared()
    _ = memory.scrolled(to: place, in: window)

    memory.forget()
    memory.viewAppeared()

    #expect(memory.scrolled(to: .zero, in: window) == nil)
  }

  @Test
  func `a first view stays where its document starts`() {
    memory.viewAppeared()

    #expect(memory.scrolled(to: place, in: window) == nil)
  }
}
