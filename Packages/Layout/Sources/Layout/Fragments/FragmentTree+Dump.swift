import DisplayList

extension FragmentTree {
  /// The tree as text, one fragment per line, children indented under their
  /// parent. The same tree always gives the same text, so tests compare it.
  ///
  ///     viewport 800x600
  ///     block node=0 (0,0) 800x116
  ///       block node=1 (8,8) 784x100 margin=[8 8 8 8] padding=[10 10 10 10]
  ///
  /// Positions here are absolute: relative to the top-left corner of the
  /// viewport, like `getBoundingClientRect()` in a browser, and unlike the
  /// rectangles in the tree, which are relative to the parent fragment.
  /// Numbers are rounded to a thousandth of a pixel. Edge sizes are top,
  /// right, bottom, left, and are left out when all four are zero. A table
  /// with captions also says where in it its bordered box is, and one with
  /// collapsed borders has them before its children. A cell has its column
  /// group and column there, and where each is. A line that `text-overflow`
  /// hides part of says where the visible part starts and ends, and has its
  /// ellipses before its children, as has the last line that shows in a
  /// line-clamp container. What comes after that is `suppressed`.
  public func dump() -> String {
    var lines = ["viewport \(Dump.number(viewport.width))x\(Dump.number(viewport.height))"]
    if let root {
      Dump.append(.box(root), offset: .zero, depth: 0, to: &lines)
    }
    return lines.joined(separator: "\n") + "\n"
  }
}

/// How ``FragmentTree/dump()`` writes its lines.
enum Dump {
  /// Appends the line for `fragment` and the lines of everything inside it.
  static func append(_ fragment: Fragment, offset: Point, depth: Int, to lines: inout [String]) {
    let rectangle = fragment.rectangle
    let origin = Point(x: offset.x + rectangle.origin.x, y: offset.y + rectangle.origin.y)
    let indentation = String(repeating: "  ", count: depth)
    var line = "\(indentation)\(label(of: fragment))"
    line += " (\(number(origin.x)),\(number(origin.y)))"
    line += " \(number(rectangle.size.width))x\(number(rectangle.size.height))"
    line += details(of: fragment) + (fragment.isSuppressed ? " suppressed" : "")
    lines.append(line)
    if case .box(let box) = fragment {
      lines += (box.tableColumns ?? []).map {
        "\(indentation)  column node=\($0.node.index) \(place(of: $0.rectangle, offset: origin))"
      }
      lines += (box.collapsedBorders ?? []).map {
        "\(indentation)  \(label(of: $0, offset: origin))"
      }
    }
    if case .line(let line) = fragment {
      for mark in (line.truncation?.marks ?? []) + [line.ellipsis].compactMap(\.self) {
        append(.text(mark), offset: origin, depth: depth + 1, to: &lines)
      }
    }
    for child in fragment.children {
      append(child, offset: origin, depth: depth + 1, to: &lines)
    }
  }

  /// The fragment's kind and where it came from.
  static func label(of fragment: Fragment) -> String {
    switch fragment {
    case .box(let box):
      box.kind.rawValue + (box.node.map { " node=\($0.index)" } ?? " anonymous")
    case .line: "line"
    case .text(let text): "text node=\(text.node.index)"
    }
  }

  /// What follows the rectangle on a fragment's line.
  static func details(of fragment: Fragment) -> String {
    switch fragment {
    case .box(let box):
      edges("margin", box.margin) + edges("border", box.border) + edges("padding", box.padding)
        + (box.tableGrid.map(grid) ?? "") + (box.isHiddenEmptyCell == true ? " hidden" : "")
    case .line(let line):
      " baseline=\(number(line.baseline))" + (line.truncation.map(visible) ?? "")
    case .text(let text):
      " baseline=\(number(text.baseline)) \(text.text.debugDescription)"
    }
  }

  /// Where the visible part of a line goes from and to, from its left edge.
  static func visible(of truncation: LineTruncation) -> String {
    let edges = [truncation.left, truncation.right].map { $0.map(number) ?? "" }
    return " visible=[\(edges.joined(separator: ".."))]"
  }

  /// One of a table's collapsed borders, whose table is at `offset`.
  static func label(of border: CollapsedBorderPiece, offset: Point) -> String {
    let place = place(of: border.rectangle, offset: offset)
    return "\(border.axis.rawValue) border \(place) \(border.style.rawValue)"
  }

  /// Where a rectangle inside the box at `offset` is, and its size.
  static func place(of rectangle: Rectangle, offset: Point) -> String {
    let origin = "\(number(offset.x + rectangle.origin.x)),\(number(offset.y + rectangle.origin.y))"
    return "(\(origin)) \(number(rectangle.size.width))x\(number(rectangle.size.height))"
  }

  /// A table's bordered box, relative to the table's own.
  static func grid(_ box: Rectangle) -> String {
    " grid=(\(number(box.origin.x)),\(number(box.origin.y)))"
      + " \(number(box.size.width))x\(number(box.size.height))"
  }

  /// One set of edge sizes, or nothing when they are all zero.
  static func edges(_ name: String, _ sizes: EdgeSizes) -> String {
    guard sizes != .zero else { return "" }
    let values = [sizes.top, sizes.right, sizes.bottom, sizes.left].map(number)
    return " \(name)=[\(values.joined(separator: " "))]"
  }

  /// A number rounded to a thousandth, without a trailing `.0`.
  static func number(_ value: Double) -> String {
    let rounded = (value * 1000).rounded() / 1000
    let text = String(rounded == 0 ? 0 : rounded)
    return text.hasSuffix(".0") ? String(text.dropLast(2)) : text
  }
}
