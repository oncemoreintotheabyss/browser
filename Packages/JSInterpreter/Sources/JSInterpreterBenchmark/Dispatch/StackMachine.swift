import JSHeap

/// A stack machine: operands are pushed on an operand stack that sits in the
/// register file above the locals, and every operation pops its inputs.
enum StackInstruction {
  case push(Double)
  case load(Int)
  case store(Int)
  case add
  case lessThan
  case jumpIfFalse(Int)
  case jump(Int)
  case halt
}

enum StackMachine {
  /// `sum = 0; for (i = 0; i < n; i = i + 1) sum = sum + i` with locals
  /// sum, i, n in registers 0, 1, 2.
  static func sumProgram() -> [StackInstruction] {
    [
      .push(0), .store(0), .push(0), .store(1),
      .load(1), .load(2), .lessThan, .jumpIfFalse(17),
      .load(0), .load(1), .add, .store(0),
      .load(1), .push(1), .add, .store(1),
      .jump(4),
    ]
      + [.load(0), .halt]
  }

  static func run(_ code: [StackInstruction], heap: inout JSHeap, base: Int) -> JSValue {
    var position = 0
    var top = base + 3
    while true {
      switch code[position] {
      case .push(let number):
        heap[register: top] = .number(number)
        top += 1
      case .load(let local):
        heap[register: top] = heap[register: base + local]
        top += 1
      case .store(let local):
        top -= 1
        heap[register: base + local] = heap[register: top]
      case .add:
        top -= 1
        heap[register: top - 1] = add(heap[register: top - 1], heap[register: top])
      case .lessThan:
        top -= 1
        heap[register: top - 1] = lessThan(heap[register: top - 1], heap[register: top])
      case .jumpIfFalse(let target):
        top -= 1
        if heap[register: top] == .false { position = target - 1 }
      case .jump(let target): position = target - 1
      case .halt: return heap[register: top - 1]
      }
      position += 1
    }
  }
}

@inline(__always)
func add(_ left: JSValue, _ right: JSValue) -> JSValue {
  if let left = left.number, let right = right.number { return .number(left + right) }
  return slowPath(left, right)
}

@inline(__always)
func lessThan(_ left: JSValue, _ right: JSValue) -> JSValue {
  if let left = left.number, let right = right.number { return .boolean(left < right) }
  return slowPath(left, right)
}

/// Where the real interpreter would convert operands. Never reached here.
@inline(never)
func slowPath(_ left: JSValue, _ right: JSValue) -> JSValue {
  fatalError("The prototype only adds and compares numbers")
}
