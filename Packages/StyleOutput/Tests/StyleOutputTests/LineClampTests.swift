import Foundation
import StyleOutput
import Testing

@Suite struct LineClampTests {
  private func style(_ json: String) throws -> ComputedStyle {
    try JSONDecoder().decode(ComputedStyle.self, from: Data(json.utf8))
  }

  @Test func clampsAVerticalBox() throws {
    let style = try style(
      #"{"display":"-webkit-box","-webkit-box-orient":"vertical","-webkit-line-clamp":3}"#)

    #expect(style.lineClamp == 3)
    #expect(style.resolvedDisplay == .flowRoot)
    #expect(style.displayWithoutWebKitBox == .flowRoot)
  }

  @Test func clampsAnInlineVerticalBox() throws {
    let style = try style(
      #"{"display":"-webkit-inline-box","-webkit-box-orient":"vertical","-webkit-line-clamp":1}"#)

    #expect(style.lineClamp == 1)
    #expect(style.resolvedDisplay == .inlineBlock)
  }

  @Test(arguments: [
    #"{"display":"-webkit-box","-webkit-line-clamp":3}"#,
    #"{"display":"-webkit-box","-webkit-box-orient":"vertical"}"#,
  ])
  func anUnclampedBoxIsAFlexContainer(json: String) throws {
    let style = try style(json)

    #expect(style.lineClamp == nil)
    #expect(style.resolvedDisplay.keyword == "-webkit-box")
    #expect(style.displayWithoutWebKitBox.keyword == "flex")
  }

  @Test func clampsNoOtherDisplay() throws {
    let style = try style(
      #"{"display":"block","-webkit-box-orient":"vertical","-webkit-line-clamp":3}"#)

    #expect(style.lineClamp == nil)
    #expect(style.displayWithoutWebKitBox == .block)
  }
}
