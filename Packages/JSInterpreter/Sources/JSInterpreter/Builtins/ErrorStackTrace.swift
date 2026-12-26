import JSBytecode
import JSHeap

/// The stack trace an error records when it is made, for
/// `Error.prototype.stack`: in its [[ErrorData]] slots, whether the
/// innermost frame's position is still to be filled, then a pair for each
/// running frame, innermost first: a code number and next instruction, or
/// for a built-in function running between frames, the function and
/// undefined.
///
/// A frame's next instruction is saved when it calls, so the innermost
/// frame's is current for an error a constructor makes; for an error the
/// engine throws, from an instruction or from a built-in that instruction
/// reached (through a call, a getter, or a conversion), the run loop fills it
/// in when it catches the error.
extension JSRuntime {
  /// The most frames a trace records, as JavaScriptCore's default.
  static let stackTraceLimit = 100

  /// The slot values of a new error's stack trace; `isPending` when the
  /// innermost frame's position is filled in when the error is caught.
  /// An error constructor leaves itself out (`isMadeByConstructor`), as
  /// JavaScriptCore does.
  func stackTraceSlots(isPending: Bool, isMadeByConstructor: Bool = false) -> [JSValue] {
    var entries: [(JSValue, JSValue)] = []
    var builtin = builtinCalls.count - 1
    if isMadeByConstructor, builtin >= 0, builtinCalls[builtin].frameCount == frames.count {
      builtin -= 1
    }
    for frameIndex in frames.indices.reversed() {
      while builtin >= 0, builtinCalls[builtin].frameCount > frameIndex {
        appendBuiltinEntry(builtinCalls[builtin], to: &entries)
        builtin -= 1
      }
      let frame = frames[frameIndex]
      entries.append((.number(Double(frame.codeID)), .number(Double(frame.next))))
    }
    var values: [JSValue] = [.boolean(isPending)]
    for (first, second) in entries.prefix(Self.stackTraceLimit) {
      values.append(first)
      values.append(second)
    }
    return values
  }

  private func appendBuiltinEntry(_ call: BuiltinCall, to entries: inout [(JSValue, JSValue)]) {
    if call.callee.isObject { entries.append((call.callee, .undefined)) }
  }

  /// Fills in the innermost frame's position of a pending trace, for an
  /// error caught by the run loop in the frame it was made in, or in the
  /// frame whose instruction reached the built-in that made it.
  mutating func completeStackTrace(of value: JSValue, _ state: ExecutionState) {
    guard let object = value.object, let slots = heap.internalSlots(of: object),
      slots.kind == InternalSlotKind.errorData.rawValue, slots.values.count >= 3,
      slots.values[0].boolean == true,
      let position = innermostFramePosition(slots.values),
      slots.values[position - 1].number == Double(state.codeID)
    else { return }
    heap.withInternalSlots(of: object) {
      $0.values[0] = .boolean(false)
      $0.values[position] = .number(Double(state.next))
    }
  }

  /// Where the trace keeps the innermost frame's next instruction: past
  /// the built-ins running above it.
  private func innermostFramePosition(_ values: [JSValue]) -> Int? {
    var index = 1
    while index + 1 < values.count {
      if values[index].isNumber { return index + 1 }
      index += 2
    }
    return nil
  }

  /// The trace as text: `name@url:line:column` for each frame, innermost
  /// first, `global code` naming the top level of a script, module, or
  /// eval; empty for an error with no trace.
  func stackTraceText(of error: JSObject) -> String {
    guard let values = heap.internalSlots(of: error)?.values, values.count >= 3 else { return "" }
    var lines: [String] = []
    var index = 1
    while index + 1 < values.count {
      if let function = values[index].object {
        lines.append(builtinStackTraceLine(function))
        index += 2
        continue
      }
      let codeID = Int(values[index].number ?? -1)
      let next = Int(values[index + 1].number ?? 0)
      if codes.indices.contains(codeID) { lines.append(stackTraceLine(codes[codeID], next: next)) }
      index += 2
    }
    return lines.joined(separator: "\n")
  }

  /// A built-in's line, `name@[native code]`, named by its own `name` if
  /// that is a string data property, so reading it runs no code.
  private func builtinStackTraceLine(_ function: JSObject) -> String {
    let name = heap.getOwnProperty(function, keys.name)?.value?.string
    return (name.map { heap.repairedSwiftString(of: $0) } ?? "") + "@[native code]"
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
