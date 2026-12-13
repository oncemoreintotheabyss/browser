import JSParser

/// `break`, `continue`, and `return`, which close iterators and run
/// `finally` blocks on their way out.
extension FunctionCompiler {
  mutating func compileBreak(_ label: JSNodeID?, at node: JSNodeID) throws(JSCompileError) {
    let target = controls.lastIndex { entry in
      if let label, case .identifier(let name) = tree[label].kind {
        return entry.labels.contains(name)
      }
      switch entry.kind {
      case .loop, .switchStatement: return true
      default: return false
      }
    }
    guard let target else { throw error("A break with no target", at: node) }
    emitExit(to: target, isContinue: false)
  }

  mutating func compileContinue(_ label: JSNodeID?, at node: JSNodeID) throws(JSCompileError) {
    let target = controls.lastIndex { entry in
      guard entry.isLoop else { return false }
      guard let label, case .identifier(let name) = tree[label].kind else { return true }
      return entry.labels.contains(name)
    }
    guard let target else { throw error("A continue with no target", at: node) }
    emitExit(to: target, isContinue: true)
  }

  /// Leaves every entry above `target`, then jumps to the target's end or
  /// its next iteration. A `finally` on the way takes over the rest of the
  /// exit, which its dispatch finishes.
  mutating func emitExit(to target: Int, isContinue: Bool) {
    var index = controls.count - 1
    while index > target {
      switch controls[index].kind {
      case .iterator(let record, let isAsync):
        // `continue` to the loop the iterator belongs to keeps it open.
        if !(isContinue && index == target + 1) { emitIteratorClose(record, isAsync: isAsync) }
      case .finally(var state):
        enterFinally(&state, for: .jump(entry: target, isContinue: isContinue))
        controls[index].kind = .finally(state)
        return
      default: break
      }
      index -= 1
    }
    let jump = emitJump { .jump($0) }
    if isContinue {
      controls[target].continueJumps.append(jump)
    } else {
      controls[target].breakJumps.append(jump)
    }
  }

  mutating func emitReturn(_ value: Register) {
    for index in controls.indices.reversed() {
      switch controls[index].kind {
      case .iterator(let record, let isAsync): emitIteratorClose(record, isAsync: isAsync)
      case .finally(var state):
        emit(.move(state.completionValue, value))
        enterFinally(&state, for: .return)
        controls[index].kind = .finally(state)
        return
      default: break
      }
    }
    emitFunctionReturn(value)
  }

  /// Records the exit, sets the completion kind to its code, and jumps into
  /// the `finally` block.
  private mutating func enterFinally(_ state: inout FinallyState, for exit: FinallyExit) {
    let position = state.exits.firstIndex(of: exit) ?? state.exits.count
    if position == state.exits.count { state.exits.append(exit) }
    emit(.loadInteger(state.completionKind, Int32(position + 2)))
    state.entries.append(emitJump { .jump($0) })
  }

  /// After a `finally` block: rethrows, or finishes the exit that entered
  /// it, or falls through.
  mutating func emitFinallyDispatch(_ state: FinallyState) {
    let mark = nextRegister
    let code = allocate()
    let test = allocate()
    var exits: [(Int32, FinallyExit?)] = [(1, nil)]
    for (position, exit) in state.exits.enumerated() { exits.append((Int32(position + 2), exit)) }
    for (value, exit) in exits {
      emit(.loadInteger(code, value))
      emit(.strictEqual(test, state.completionKind, code))
      let skip = emitJump { .jumpIfFalse(test, $0) }
      switch exit {
      case nil: emit(.throw(state.completionValue))
      case .return: emitReturn(state.completionValue)
      case .jump(let entry, let isContinue): emitExit(to: entry, isContinue: isContinue)
      }
      bind(skip, to: here)
    }
    release(to: mark)
  }
}
