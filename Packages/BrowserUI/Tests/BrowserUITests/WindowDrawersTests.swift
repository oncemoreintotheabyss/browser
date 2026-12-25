import BrowserData
import Testing

@testable import BrowserUI

@MainActor
struct WindowDrawersTests {
  let drawers = WindowDrawers()

  @Test
  func `a window starts with both drawers open, tabs on the left`() {
    #expect(drawers.isOpen(.tabs))
    #expect(drawers.isOpen(.actions))
    #expect(drawers.leadingDrawer == .tabs)
    #expect(drawers.trailingDrawer == .actions)
    #expect(drawers.tabsLayout == .iconAndTitle)
  }

  @Test
  func `toggling a drawer closes only that one, and toggling again opens it`() {
    drawers.toggle(.tabs)

    #expect(!drawers.isOpen(.tabs))
    #expect(drawers.isOpen(.actions))

    drawers.toggle(.tabs)

    #expect(drawers.isOpen(.tabs))
  }

  @Test
  func `flipping swaps the drawers' sides`() {
    drawers.flip()

    #expect(drawers.leadingDrawer == .actions)
    #expect(drawers.trailingDrawer == .tabs)
  }

  @Test
  func `each drawer is as wide as its content needs`() {
    #expect(drawers.width(of: .actions) == 56)
    #expect(drawers.width(of: .tabs) == 220)

    drawers.tabsLayout = .compactIcon

    #expect(drawers.width(of: .tabs) == 48)
  }

  @Test
  func `a toggle sits 12 points in, or centered in a drawer too narrow for that`() {
    #expect(drawers.toggleInset(for: .tabs) == 12)

    drawers.tabsLayout = .compactIcon

    #expect(drawers.toggleInset(for: .tabs) == 6)

    drawers.toggle(.tabs)

    #expect(drawers.toggleInset(for: .tabs) == 12)
  }

  @Test
  func `the address capsule clears the leading drawer's toggle when that drawer is closed`() {
    #expect(drawers.addressCapsuleLeadingInset == 12)

    drawers.toggle(.tabs)

    #expect(drawers.addressCapsuleLeadingInset == 56)
  }

  @Test
  func `the address capsule clears the trailing drawer's toggle when that drawer is closed`() {
    #expect(drawers.addressCapsuleTrailingInset == 12)

    drawers.toggle(.actions)

    #expect(drawers.addressCapsuleTrailingInset == 56)
  }

  @Test
  func `the page is never narrower than the narrowest address capsule between its insets`() {
    #expect(AddressCapsule.minimumWidth == 286)
    // 12 + 286 + 12
    #expect(drawers.minimumPageWidth == 310)

    drawers.toggle(.tabs)
    drawers.toggle(.actions)

    // 56 + 286 + 56
    #expect(drawers.minimumPageWidth == 398)
  }

  @Test
  func `the drawer offers every layout the settings do not hide`() {
    let settings = DrawerSettings(hiddenTabLayouts: ["portrait", "landscape"])

    #expect(
      WindowDrawers.offeredLayouts(for: settings) == [
        .compactIcon, .largeIcon, .iconAndTitle, .portraitWithTitle, .landscapeWithTitle,
      ])
  }

  @Test
  func `hiding the layout in use falls back to the first still offered`() {
    drawers.tabsLayout = .portrait

    drawers.keepLayout(in: [.largeIcon, .iconAndTitle])

    #expect(drawers.tabsLayout == .largeIcon)

    drawers.keepLayout(in: [.compactIcon, .largeIcon])

    #expect(drawers.tabsLayout == .largeIcon)
  }

  @Test
  func `restoring a layout that no longer exists keeps the one in use`() {
    drawers.restore(
      SavedDrawers(
        isTabsDrawerOpen: false, isActionsDrawerOpen: true, isFlipped: true, tabsLayout: "gone"))

    #expect(drawers.tabsLayout == .iconAndTitle)
    #expect(!drawers.isOpen(.tabs))
    #expect(drawers.isOpen(.actions))
    #expect(drawers.isFlipped)
  }

  @Test
  func `the drawer shows the actions the settings do not hide, dropping empty groups`() {
    let settings = DrawerSettings(hiddenPageActions: ["readerMode", "flag", "bookmark"])

    #expect(
      WindowDrawers.shownActionGroups(for: settings) == [[.favorite, .readLater, .saveOffline]])
  }

  @Test
  func `a page action toggles on and off`() {
    #expect(!drawers.isOn(.saveOffline))

    drawers.toggle(.saveOffline)

    #expect(drawers.isOn(.saveOffline))
    #expect(!drawers.isOn(.readLater))

    drawers.toggle(.saveOffline)

    #expect(!drawers.isOn(.saveOffline))
  }
}
