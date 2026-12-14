import Testing

@testable import BrowserUI

/// How a page's loading progress fills the address field's background.
struct LoadingFillTests {
  @Test
  func `the fill covers the share of the field the load has reached`() {
    let fill = LoadingFill(progress: 0.25)

    #expect(fill.width(in: 200) == 50)
  }

  @Test
  func `progress outside zero to one is held to the field`() {
    #expect(LoadingFill(progress: -0.5).width(in: 200) == 0)
    #expect(LoadingFill(progress: 1.5).width(in: 200) == 200)
  }

  @Test
  func `growing animates`() {
    let fill = LoadingFill(progress: 0.1)

    #expect(fill.animates(to: LoadingFill(progress: 0.6)))
  }

  @Test
  func `shrinking jumps, since it is a new load starting`() {
    let fill = LoadingFill(progress: 1.0)

    #expect(!fill.animates(to: LoadingFill(progress: 0.1)))
  }
}
