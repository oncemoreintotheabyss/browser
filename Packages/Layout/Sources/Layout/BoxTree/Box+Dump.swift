extension Box {
  /// The box and everything in it as text, one box per line, children
  /// indented under their parent. For tests.
  ///
  ///     block node=0
  ///       block anonymous
  ///         text node=1 "Hello, "
  ///         inline node=2
  func dump() -> String {
    var lines: [String] = []
    appendDump(depth: 0, to: &lines)
    return lines.joined(separator: "\n") + "\n"
  }

  private func appendDump(depth: Int, to lines: inout [String]) {
    var line = String(repeating: "  ", count: depth) + kindName
    line += node.map { " node=\($0.index)" } ?? " anonymous"
    if case .text(let text) = kind {
      line += " \(text.debugDescription)"
    }
    if replaced != nil { line += " replaced" }
    if isFloat { line += " float=\(style.float.rawValue)" }
    if isAbsolutelyPositioned { line += " position=\(style.position.rawValue)" }
    if !hasStartEdge { line += " no-start-edge" }
    if !hasEndEdge { line += " no-end-edge" }
    lines.append(line)
    for marker in outsideMarkers {
      var markerLines: [String] = []
      marker.appendDump(depth: depth + 1, to: &markerLines)
      markerLines[0] += " outside-marker"
      lines += markerLines
    }
    for legend in renderedLegends {
      var legendLines: [String] = []
      legend.appendDump(depth: depth + 1, to: &legendLines)
      legendLines[0] += " rendered-legend"
      lines += legendLines
    }
    for child in children {
      child.appendDump(depth: depth + 1, to: &lines)
    }
  }

  private var kindName: String {
    switch kind {
    case .atomicInline: "atomic-inline"
    case .block: "block"
    case .inline: "inline"
    case .text: "text"
    }
  }
}
