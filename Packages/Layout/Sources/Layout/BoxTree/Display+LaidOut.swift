import StyleOutput

extension Display {
  /// The display a box is laid out with, for the types Layout has no layout of their own for
  /// yet: a run-in is inline, as one that does not run into a block is (CSS Display 4,
  /// section 4.1); a ruby container is an inline or block box of flow layout; and a ruby
  /// internal box is an inline box, so ruby text sits beside its base.
  var laidOut: Display {
    switch self {
    case .box(.runIn, let inside, let isListItem):
      Display.box(outside: .inline, inside: inside, isListItem: isListItem).laidOut
    case .box(let outside, .ruby, let isListItem):
      .box(outside: outside, inside: .flow, isListItem: isListItem)
    case .layoutInternal(.rubyBase), .layoutInternal(.rubyBaseContainer),
      .layoutInternal(.rubyText), .layoutInternal(.rubyTextContainer):
      .inline
    case .box, .contents, .layoutInternal, .none:
      self
    }
  }
}
