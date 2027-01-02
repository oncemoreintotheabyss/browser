extension Fragment {
  /// Whether the fragment comes after the clamp point of a line-clamp
  /// container: it and everything in it is "treated as content hidden by
  /// overflow: clip", so it is not painted, and takes no part in how far
  /// content overflows
  /// ([CSS Overflow 4, section 5.3](https://drafts.csswg.org/css-overflow-4/#visually-suppressed)).
  public var isSuppressed: Bool {
    switch self {
    case .box(let box): box.isSuppressed == true
    case .line(let line): line.isSuppressed == true
    case .text: false
    }
  }

  /// The fragments inside this one that show: all but the suppressed ones.
  public var shownChildren: [Fragment] {
    switch self {
    case .box(let box): box.shownChildren
    case .line(let line): line.children
    case .text: []
    }
  }
}

extension BoxFragment {
  /// The fragments inside this one that show: all but the suppressed ones.
  public var shownChildren: [Fragment] {
    guard children.contains(where: \.isSuppressed) else { return children }
    return children.filter { !$0.isSuppressed }
  }
}
