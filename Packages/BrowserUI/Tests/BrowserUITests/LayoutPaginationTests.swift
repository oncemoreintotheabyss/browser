import Testing

@testable import BrowserUI

struct LayoutPaginationTests {
  let layouts = TabsLayout.allCases

  @Test
  func `the current layout is centered between its neighbors`() {
    let pagination = LayoutPagination(layouts: layouts, current: .portrait)

    #expect(pagination.shown(radius: 1) == [.iconAndTitle, .portrait, .portraitWithTitle])
  }

  @Test
  func `the row slides inward at either end so it keeps its length`() {
    let first = LayoutPagination(layouts: layouts, current: .compactIcon)
    let last = LayoutPagination(layouts: layouts, current: .landscapeWithTitle)

    #expect(first.shown(radius: 1) == [.compactIcon, .largeIcon, .iconAndTitle])
    #expect(last.shown(radius: 1) == [.portraitWithTitle, .landscape, .landscapeWithTitle])
  }

  @Test
  func `a row never shows more layouts than there are`() {
    let pagination = LayoutPagination(layouts: [.compactIcon, .largeIcon], current: .largeIcon)

    #expect(pagination.shown(radius: 3) == [.compactIcon, .largeIcon])
  }

  @Test
  func `the arrows step one layout and stop at the ends`() {
    let first = LayoutPagination(layouts: layouts, current: .compactIcon)

    #expect(first.layout(steppedBy: -1) == nil)
    #expect(first.layout(steppedBy: 1) == .largeIcon)
  }

  @Test
  func `a current layout that is not offered counts as the first`() {
    let pagination = LayoutPagination(layouts: [.largeIcon, .iconAndTitle], current: .portrait)

    #expect(pagination.layout(steppedBy: 1) == .iconAndTitle)
  }
}
