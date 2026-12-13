/// One of a browser window's two drawers, which sit on either side of the
/// page. Flip Drawers swaps their sides.
enum Drawer: Sendable {
  case actions
  case tabs

  /// The name on its toggle and in the View menu.
  var title: String {
    switch self {
    case .actions: "Page Actions"
    case .tabs: "Tabs"
    }
  }
}
