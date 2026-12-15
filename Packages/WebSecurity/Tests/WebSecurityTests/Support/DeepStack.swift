import Foundation
import Synchronization

/// Runs work on a thread with a deep stack. JSParser is recursive descent and checks the stack
/// it has left; a debug build's frames are large, and Swift Testing's threads have little
/// stack, so a scenario's nested `source_context_list` is already too deep for them.
enum DeepStack {
  static let size = 16 << 20

  static func run<Value: Sendable>(_ work: @escaping @Sendable () throws -> Value) throws -> Value {
    let result = Mutex<Result<Value, any Error>?>(nil)
    let done = DispatchSemaphore(value: 0)
    let thread = Thread {
      let outcome = Result { try work() }
      result.withLock { $0 = outcome }
      done.signal()
    }
    thread.stackSize = size
    thread.start()
    done.wait()
    return try result.withLock { $0! }.get()
  }
}
