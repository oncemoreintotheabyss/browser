import JSBytecode
import JSHeap

/// The stack trace an error records when it is made, for
/// `Error.prototype.stack`: in its [[ErrorData]] slots, whether the
/// innermost frame's position is still to be filled, then each running
/// frame's code number and next instruction, innermost first.
///
/// A frame's next instruction is saved when it calls, so the innermost
/// frame's is current for an error a constructor makes; for an error the
/// engine throws from an instruction, the run loop fills it in when it
/// catches the error.
extension JSRuntime {
  /// The most frames a trace records, as JavaScriptCore's default.
  static let stackTraceLimit = 100

  /// The slot values of a new error's stack trace; `isPending` when the
  /// innermost frame's position is filled in when the error is caught.
  func stackTraceSlots(isPending: Bool) -> [JSValue] {
    var values: [JSValue] = [.boolean(isPending)]
    for frame in frames.reversed().prefix(Self.stackTraceLimit) {
      values.append(.number(Double(frame.codeID)))
      values.append(.number(Double(frame.next)))
    }
    return values
  }

  /// Fills in the innermost frame's position of a pending trace, for an
  /// error caught by the run loop in the frame it was made in.
  mutating func completeStackTrace(of value: JSValue, _ state: ExecutionState) {
    guard let object = value.object, let slots = heap.internalSlots(of: object),
      slots.kind == InternalSlotKind.errorData.rawValue, slots.values.count >= 3,
      slots.values[0].boolean == true, slots.values[1].number == Double(state.codeID)
    else { return }
    heap.withInternalSlots(of: object) {
      $0.values[0] = .boolean(false)
      $0.values[2] = .number(Double(state.next))
    }
  }

  /// The trace as text: `name@url:line:column` for each frame, innermost
  /// first, `global code` naming the top level of a script, module, or
  /// eval; empty for an error with no trace.
  func stackTraceText(of error: JSObject) -> String {
    guard let values = heap.internalSlots(of: error)?.values, values.count >= 3 else { return "" }
    var lines: [String] = []
    var index = 1
    while index + 1 < values.count {
      let codeID = Int(values[index].number ?? -1)
      let next = Int(values[index + 1].number ?? 0)
      if codes.indices.contains(codeID) { lines.append(stackTraceLine(codes[codeID], next: next)) }
      index += 2
    }
    return lines.joined(separator: "\n")
  }

  private func stackTraceLine(_ code: LoadedCode, next: Int) -> String {
    let name: String =
      if code.kind == .script {
        "global code"
      } else {
        code.name.string.map { heap.repairedSwiftString(of: $0) } ?? ""
      }
    let location = code.block.lineTable.location(of: UInt32(max(next - 1, 0)))
    let place = location.map { ":\($0.line):\($0.column)" } ?? ""
    return name + "@" + code.referrer + place
  }
}
