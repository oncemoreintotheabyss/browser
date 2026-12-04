/// What a navigation does to the session history once its document arrives.
enum NavigationKind: Equatable {
  /// A new entry after the current one: a typed address or a followed link.
  case push

  /// The current entry again.
  case reload

  /// The entry at this index: back or forward.
  case traverse(index: Int)
}
