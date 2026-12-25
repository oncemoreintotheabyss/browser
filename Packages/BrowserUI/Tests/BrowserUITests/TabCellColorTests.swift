#if os(macOS)
  import BrowserData
  import SwiftUI
  import Testing

  @testable import BrowserUI

  /// The color or grayscale setting, drawn off screen in every layout with a
  /// site whose icon is a red apple.
  @MainActor
  struct TabCellColorTests {
    let tab = BrowserTabViewModel(engine: FakeEngine(), searchProvider: .duckDuckGo)

    init() throws {
      tab.load(try #require(URL(string: "https://🍎.example/")))
    }

    @Test(arguments: TabsLayout.allCases)
    func `the current tab's icon follows its own setting`(layout: TabsLayout) throws {
      let color = try redPixels(in: layout, isSelected: true, current: .color, others: .grayscale)
      let gray = try redPixels(in: layout, isSelected: true, current: .grayscale, others: .color)

      #expect(color > gray)
    }

    @Test(arguments: TabsLayout.allCases)
    func `the other tabs' icons follow theirs`(layout: TabsLayout) throws {
      let color = try redPixels(in: layout, isSelected: false, current: .grayscale, others: .color)
      let gray = try redPixels(in: layout, isSelected: false, current: .color, others: .grayscale)

      #expect(color > 0)
      #expect(gray == 0)
    }

    /// How many clearly red pixels a tab's cell has.
    private func redPixels(
      in layout: TabsLayout, isSelected: Bool, current: ThumbnailStyle, others: ThumbnailStyle
    ) throws -> Int {
      let cell = TabCell(
        tab: tab, layout: layout, isSelected: isSelected, showsEngineName: false,
        settings: DrawerSettings(
          currentThumbnails: current, otherThumbnails: others, dimsOtherTabs: false),
        close: {}
      )
      let image = try #require(
        ImageRenderer(content: cell.frame(width: layout.drawerWidth).background(.white)).cgImage)
      let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
      let context = try #require(
        CGContext(
          data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
          bytesPerRow: image.width * 4, space: space,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
      context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
      let data = try #require(context.data)
      let bytes = UnsafeRawBufferPointer(start: data, count: image.width * image.height * 4)
      return stride(from: 0, to: bytes.count, by: 4).count { pixel in
        let red = Int(bytes[pixel])
        return red > Int(bytes[pixel + 1]) + 60 && red > Int(bytes[pixel + 2]) + 60
      }
    }
  }
#endif
