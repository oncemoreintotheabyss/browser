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
    #expect(drawers.addressCapsuleInset == 12)

    drawers.toggle(.tabs)

    #expect(drawers.addressCapsuleInset == 56)
  }

  @Test
  func `a page action toggles on and off`() {
    #expect(!drawers.isOn(.bookmark))

    drawers.toggle(.bookmark)

    #expect(drawers.isOn(.bookmark))
    #expect(!drawers.isOn(.flag))

    drawers.toggle(.bookmark)

    #expect(!drawers.isOn(.bookmark))
  }
}
