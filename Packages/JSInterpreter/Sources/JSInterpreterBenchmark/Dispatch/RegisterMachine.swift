import JSHeap

/// A register machine: every operand names a register of the frame, so an
/// operation reads its inputs and writes its result in one instruction.
enum RegisterInstruction {
  case loadNumber(Int, Double)
  case add(Int, Int, Int)
  case lessThan(Int, Int, Int)
  case jumpIfFalse(Int, Int)
  case jump(Int)
  case halt(Int)
}

enum RegisterMachine {
  /// The same loop as `StackMachine.sumProgram()`: registers 0 to 2 are sum,
  /// i, and n; 3 is the constant 1 and 4 a temporary.
  static func sumProgram() -> [RegisterInstruction] {
    [
      .loadNumber(0, 0), .loadNumber(1, 0), .loadNumber(3, 1),
      .lessThan(4, 1, 2), .jumpIfFalse(4, 8),
      .add(0, 0, 1), .add(1, 1, 3),
      .jump(3),
      .halt(0),
    ]
  }

  static func run(_ code: [RegisterInstruction], heap: inout JSHeap, base: Int) -> JSValue {
    var position = 0
    while true {
      switch code[position] {
      case .loadNumber(let destination, let number):
        heap[register: base + destination] = .number(number)
      case .add(let destination, let left, let right):
        heap[register: base + destination] = add(
          heap[register: base + left], heap[register: base + right])
      case .lessThan(let destination, let left, let right):
        heap[register: base + destination] = lessThan(
          heap[register: base + left], heap[register: base + right])
      case .jumpIfFalse(let condition, let target):
        if heap[register: base + condition] == .false { position = target - 1 }
      case .jump(let target): position = target - 1
      case .halt(let result): return heap[register: base + result]
      }
      position += 1
    }
  }
}
