import StyleOutput

/// The columns or the rows of a table, once sized, and the `border-spacing`
/// between them. Places are from the first track's start: the spacing before
/// it and after the last is the table's.
struct TableTracks {
  let sizes: [Double]
  let spacing: Double

  /// From the first track's start to the last one's end.
  var extent: Double { extent(of: sizes.indices) }

  /// From the start of the first of `tracks` to the end of the last, the
  /// spacing between them included.
  func extent(of tracks: Range<Int>) -> Double {
    sizes[tracks].reduce(0, +) + spacing * Double(max(0, tracks.count - 1))
  }

  /// Where track `index` starts.
  func start(of index: Int) -> Double {
    sizes[..<index].reduce(0, +) + spacing * Double(index)
  }
}

extension Box {
  /// How far apart the table's cells are: its `border-spacing`, when its cells
  /// have borders of their own.
  var cellSpacing: BorderSpacing {
    style.borderCollapse == .separate ? style.borderSpacing : .zero
  }
}
