import JSParser

/// A statement that `break`, `continue`, or `return` can leave or must pass
/// through on the way out.
struct ControlEntry {
  enum Kind {
    /// A loop: `continue` goes to its next iteration.
    case loop
    /// A `switch`, which an unlabeled `break` leaves.
    case switchStatement
    /// A labeled statement that is not a loop: only a labeled `break`.
    case labeledBlock
    /// A `try` with a `finally`, which every exit runs first.
    case finally(FinallyState)
    /// A `for-of` or `for await` loop's iterator, which every exit but
    /// `continue` closes (awaiting its `return` for `for await`).
    case iterator(Register, isAsync: Bool)
  }

  var kind: Kind
  var labels: [JSNameID] = []
  var breakJumps: [Int] = []
  var continueJumps: [Int] = []

  var isLoop: Bool {
    if case .loop = kind { return true }
    return false
  }
}

/// How a `finally` block was entered, and what to do after it.
struct FinallyState {
  /// 0 for falling out of the `try`, 1 for an exception, 2 and up for the
  /// exits in `exits`.
  var completionKind: Register
  /// The exception or the returned value.
  var completionValue: Register
  /// Jumps into the `finally` block.
  var entries: [Int] = []
  var exits: [FinallyExit] = []
}

/// A `break`, `continue`, or `return` that left a `try` through its
/// `finally`, to finish once the `finally` block is done.
enum FinallyExit: Equatable {
  case jump(entry: Int, isContinue: Bool)
  case `return`
}
