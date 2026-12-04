import DisplayList
import StyleOutput

/// Reaching into a finished fragment tree by the indices of children on
/// the way down, for ``AbsolutePositioning``.
extension BoxFragment {
  /// Removes the descendant at `path`, which is not empty.
  mutating func removeDescendant(at path: ArraySlice<Int>) {
    guard let index = path.first else { return }
    if path.count == 1 {
      children.remove(at: index)
    } else {
      children[index].removeDescendant(at: path.dropFirst())
    }
  }

  /// Inserts `fragment` among the children of the box fragment at `path`
  /// (this one when it is empty), at `index`.
  mutating func insert(_ fragment: Fragment, under path: ArraySlice<Int>, at index: Int) {
    guard let first = path.first else {
      children.insert(fragment, at: index)
      return
    }
    children[first].insert(fragment, under: path.dropFirst(), at: index)
  }
}

extension Fragment {
  fileprivate mutating func removeDescendant(at path: ArraySlice<Int>) {
    changeChildren { $0.removeDescendant(at: path) }
  }

  fileprivate mutating func insert(
    _ fragment: Fragment,
    under path: ArraySlice<Int>,
    at index: Int
  ) {
    changeChildren { $0.insert(fragment, under: path, at: index) }
  }

  /// Runs `change` on a box fragment that holds this fragment's children;
  /// for a line, on a stand-in holding the line's.
  private mutating func changeChildren(_ change: (inout BoxFragment) -> Void) {
    switch self {
    case .box(var box):
      change(&box)
      self = .box(box)
    case .line(var line):
      var holder = BoxFragment(kind: .block, node: nil, borderBox: line.rectangle)
      holder.children = line.children
      change(&holder)
      line.children = holder.children
      self = .line(line)
    case .text:
      break
    }
  }
}
