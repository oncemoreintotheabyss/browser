import BrowserData

extension DrawerSettings {
  func shows(_ layout: TabsLayout) -> Bool {
    !hiddenTabLayouts.contains(layout.rawValue)
  }

  /// Whether `layout` is the only one shown, which cannot be turned off.
  func isLastShown(_ layout: TabsLayout) -> Bool {
    TabsLayout.allCases.filter(shows) == [layout]
  }

  /// Shows or hides `layout`; the last layout shown stays on.
  mutating func show(_ layout: TabsLayout, _ isShown: Bool) {
    if isShown {
      hiddenTabLayouts.remove(layout.rawValue)
    } else if !isLastShown(layout) {
      hiddenTabLayouts.insert(layout.rawValue)
    }
  }

  func shows(_ action: PageAction) -> Bool {
    !hiddenPageActions.contains(action.rawValue)
  }

  /// Shows or hides `action`.
  mutating func show(_ action: PageAction, _ isShown: Bool) {
    if isShown {
      hiddenPageActions.remove(action.rawValue)
    } else {
      hiddenPageActions.insert(action.rawValue)
    }
  }
}
