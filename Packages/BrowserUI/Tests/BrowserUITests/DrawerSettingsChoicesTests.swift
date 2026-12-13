import BrowserData
import Testing

@testable import BrowserUI

/// Turning tab layouts and page actions on and off in Settings.
struct DrawerSettingsChoicesTests {
  @Test
  func `a layout turned off is hidden, and turned on again is shown`() {
    var settings = DrawerSettings()

    settings.show(.portrait, false)

    #expect(!settings.shows(.portrait))
    #expect(settings.hiddenTabLayouts == ["portrait"])

    settings.show(.portrait, true)

    #expect(settings.shows(.portrait))
  }

  @Test
  func `the last layout shown stays on`() {
    var settings = DrawerSettings()
    for layout in TabsLayout.allCases.dropFirst() {
      settings.show(layout, false)
    }

    settings.show(.compactIcon, false)

    #expect(settings.shows(.compactIcon))
    #expect(settings.isLastShown(.compactIcon))
  }

  @Test
  func `an action turned off is hidden`() {
    var settings = DrawerSettings()

    settings.show(.flag, false)

    #expect(!settings.shows(.flag))
    #expect(settings.shows(.bookmark))
  }
}
