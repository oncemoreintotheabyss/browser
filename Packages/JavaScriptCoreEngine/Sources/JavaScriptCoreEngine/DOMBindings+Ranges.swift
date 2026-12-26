import DOM

/// Native functions behind `Range`, through the DOM's own boundary point algorithms: a
/// node's length and index, the position of one boundary point relative to another, and a
/// range's string. A boundary point crosses as a node handle and an offset.
///
/// https://dom.spec.whatwg.org/#interface-range
extension DOMBindings {
  func installRangeFunctions() {
    define("nodeLength") { [unowned self] arguments in
      guard let node = arguments.node(0) else { return .number(0) }
      return .number(self.host.tree.dom.length(of: node))
    }
    define("nodeIndex") { [unowned self] arguments in
      guard let node = arguments.node(0) else { return .number(0) }
      return .number(self.host.tree.dom.index(of: node))
    }
    // `boundaryPointPosition(node, offset, otherNode, otherOffset)`: "before", "equal", or
    // "after", or the empty string when the two are in different trees.
    define("boundaryPointPosition") { [unowned self] arguments in
      guard let point = arguments.boundaryPoint(0), let other = arguments.boundaryPoint(2) else {
        return .string("")
      }
      switch self.host.tree.dom.position(of: point, relativeTo: other) {
      case .before: return .string("before")
      case .equal: return .string("equal")
      case .after: return .string("after")
      case nil: return .string("")
      }
    }
    // `rangeString(startNode, startOffset, endNode, endOffset)`.
    define("rangeString") { [unowned self] arguments in
      guard let start = arguments.boundaryPoint(0), let end = arguments.boundaryPoint(2) else {
        return .string("")
      }
      return .string(self.host.tree.dom.string(of: StaticRange(start: start, end: end)))
    }
    installRangeContentsFunctions()
  }

  /// The DOM's range contents algorithms. Each takes the range as its first four arguments;
  /// those that change the tree answer the range as the DOM leaves it, with the fragment they
  /// made, if any.
  private func installRangeContentsFunctions() {
    define("cloneRangeContents") { [unowned self] arguments throws(DOMError) in
      guard let range = arguments.range(0) else { return .nothing }
      let fragment = try self.host.tree.dom.cloneContents(of: range)
      // Copies of script elements are taken as started, as `cloneNode()`'s are.
      self.markScriptsStarted(in: fragment)
      return .node(fragment)
    }
    define("extractRangeContents") { [unowned self] arguments throws(DOMError) in
      guard var range = arguments.range(0) else { return .nothing }
      let fragment = try self.host.tree.dom.extractContents(of: &range)
      self.treeDidChange()
      return .range(range, fragment)
    }
    define("deleteRangeContents") { [unowned self] arguments throws(DOMError) in
      guard var range = arguments.range(0) else { return .nothing }
      try self.host.tree.dom.deleteContents(of: &range)
      self.treeDidChange()
      return .range(range, nil)
    }
    define("insertIntoRange") { [unowned self] arguments throws(DOMError) in
      guard var range = arguments.range(0), let node = arguments.node(4) else { return .nothing }
      try self.host.tree.dom.insert(node, into: &range)
      self.treeDidChange()
      return .range(range, nil)
    }
    define("surroundRangeContents") { [unowned self] arguments throws(DOMError) in
      guard var range = arguments.range(0), let newParent = arguments.node(4) else {
        return .nothing
      }
      try self.host.tree.dom.surroundContents(of: &range, with: newParent)
      self.treeDidChange()
      return .range(range, nil)
    }
  }
}

extension NativeArguments {
  /// The boundary point of the node handle at `index` and the offset after it.
  func boundaryPoint(_ index: Int) -> BoundaryPoint? {
    guard let node = node(index) else { return nil }
    return BoundaryPoint(node: node, offset: integer(index + 1))
  }

  /// The range whose start and end are the boundary points at `index` and `index + 2`.
  func range(_ index: Int) -> StaticRange? {
    guard let start = boundaryPoint(index), let end = boundaryPoint(index + 2) else { return nil }
    return StaticRange(start: start, end: end)
  }
}
