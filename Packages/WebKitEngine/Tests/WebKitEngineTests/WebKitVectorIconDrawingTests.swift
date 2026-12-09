import EngineInterface
import Foundation
import Testing
import WebKit

@testable import WebKitEngine

/// The drawing script on its own, so that when it fails the error WebKit
/// throws is in the test's output (the icon loader falls back quietly).
@MainActor
struct WebKitVectorIconDrawingTests {
  @Test func `the fixture's SVG icon draws to a PNG data URL`() async throws {
    let webPage = WebPage()
    webPage.load(Fixture.vectorIcon.url)
    try await wait { !webPage.isLoading && webPage.url != nil }

    let svg = """
      data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='16' height='16'%3E\
      %3Ccircle cx='8' cy='8' r='8' fill='%23c03080'/%3E%3C/svg%3E
      """
    let arguments: [String: Any] = ["url": svg, "size": IconLink.preferredPixelSize]
    let canvasWorks = await CanvasEncoding.works(in: webPage)
    do {
      let result = try await webPage.callJavaScript(
        WebKitVectorIcon.drawScript, arguments: arguments, contentWorld: .defaultClient)
      let dataURL = try #require(result as? String)
      withKnownIssue("This machine's WebKit cannot read a canvas back") {
        #expect(dataURL.hasPrefix("data:image/png;base64,"))
      } when: {
        !canvasWorks
      }
    } catch {
      Issue.record("The drawing script threw: \(error)")
    }
  }
}
