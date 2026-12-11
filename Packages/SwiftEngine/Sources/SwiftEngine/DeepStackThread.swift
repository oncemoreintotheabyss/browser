import Foundation

/// Runs work on a thread of its own with a large stack.
///
/// Style, layout, and paint recurse once per level of the document, and Swift concurrency's
/// threads have small stacks (about 512 KB) that cannot be made larger, so a deeply nested page
/// overflows them. Browser engines give their layout threads large stacks for the same reason.
enum DeepStackThread {
  /// 64 MB, reserved but only touched as deep as the work goes.
  static let stackSize = 64 * 1024 * 1024

  /// The value of `work`, run on a new thread with `stackSize` of stack.
  static func run<Value: Sendable>(_ work: @escaping @Sendable () -> Value) async -> Value {
    await withCheckedContinuation { continuation in
      let thread = Thread {
        continuation.resume(returning: work())
      }
      thread.stackSize = stackSize
      thread.start()
    }
  }
}
