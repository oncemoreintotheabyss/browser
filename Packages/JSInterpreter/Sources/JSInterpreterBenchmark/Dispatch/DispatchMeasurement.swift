import JSHeap

/// Runs the same counting loop on each candidate machine, over the real
/// heap's register file, and reports nanoseconds per loop iteration.
struct DispatchMeasurement {
  let iterations: Int
  let rounds: Int

  var expected: Double { Double(iterations) * Double(iterations - 1) / 2 }

  func measure() -> [[String]] {
    var heap = JSHeap()
    heap.pushRegisters(32)
    heap[register: 2] = .number(Double(iterations))
    let stack = StackMachine.sumProgram()
    let register = RegisterMachine.sumProgram()
    let grouped = GroupedRegisterMachine.sumProgram()
    let words = WordRegisterMachine.sumProgram()
    return [
      row("stack, enum", 13) { StackMachine.run(stack, heap: &heap, base: 0) },
      row("register, enum", 5) { RegisterMachine.run(register, heap: &heap, base: 0) },
      row("register, enum of enums, groups inlined", 5) {
        GroupedRegisterMachine.run(grouped, heap: &heap, base: 0)
      },
      row("register, fixed-width words", 5) {
        WordRegisterMachine.run(words, heap: &heap, base: 0)
      },
    ]
  }

  private func row(_ title: String, _ instructionsPerIteration: Int, _ job: () -> JSValue)
    -> [String]
  {
    var timing = Timing()
    for _ in 0..<rounds {
      timing.record {
        let result = job()
        guard result.number == expected else { fatalError("\(title) computed the wrong sum") }
      }
    }
    return [title, String(instructionsPerIteration), timing.perItem(iterations)]
  }
}
