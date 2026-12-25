import EngineInterface
import SwiftUI
import Testing

@testable import BrowserUI

/// What a tab shows for its engine: the engine's own symbol, else its name.
/// A symbol is as large as a site icon, and a name is wider.
@MainActor
struct EngineMarkTests {
  @Test
  func `an engine with a symbol shows it, whatever the engine is called`() throws {
    let size = try size(of: FakeEngine(symbolName: "square.2.layers.3d.fill"))

    #expect(size == CGSize(width: 16, height: 16))
  }

  @Test
  func `an engine with no symbol shows its name, even one called WebKit`() throws {
    let size = try size(of: FakeEngine(name: "WebKit"))

    #expect(size.width > 16)
  }

  private func size(of engine: any Engine) throws -> CGSize {
    let image = try #require(ImageRenderer(content: EngineMark(engine: engine)).cgImage)
    return CGSize(width: image.width, height: image.height)
  }
}
