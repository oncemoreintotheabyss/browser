import JSHeap

/// The register machine with its instructions grouped by kind, an enum of
/// enums, so each group's switch is its own function. A run loop for a full
/// instruction set has to be split somehow to fit the lint limit of 50 lines
/// per function; this measures what the split costs.
enum GroupedInstruction {
  case data(DataInstruction)
  case arithmetic(ArithmeticInstruction)
  case control(ControlInstruction)
}

enum DataInstruction {
  case loadNumber(UInt16, Double)
}

enum ArithmeticInstruction {
  case add(UInt16, UInt16, UInt16)
  case lessThan(UInt16, UInt16, UInt16)
}

enum ControlInstruction {
  case jumpIfFalse(UInt16, Int32)
  case jump(Int32)
  case halt(UInt16)
}

struct GroupedRegisterMachine {
  var position = 0
  let base: Int

  static func sumProgram() -> [GroupedInstruction] {
    [
      .data(.loadNumber(0, 0)), .data(.loadNumber(1, 0)), .data(.loadNumber(3, 1)),
      .arithmetic(.lessThan(4, 1, 2)), .control(.jumpIfFalse(4, 8)),
      .arithmetic(.add(0, 0, 1)), .arithmetic(.add(1, 1, 3)),
      .control(.jump(3)),
      .control(.halt(0)),
    ]
  }

  static func run(_ code: [GroupedInstruction], heap: inout JSHeap, base: Int) -> JSValue {
    var machine = Self(base: base)
    while true {
      switch code[machine.position] {
      case .data(let instruction): machine.execute(instruction, &heap)
      case .arithmetic(let instruction): machine.execute(instruction, &heap)
      case .control(let instruction):
        if let result = machine.execute(instruction, &heap) { return result }
      }
      machine.position += 1
    }
  }

  @inline(__always)
  mutating func execute(_ instruction: DataInstruction, _ heap: inout JSHeap) {
    switch instruction {
    case .loadNumber(let destination, let number):
      heap[register: base + Int(destination)] = .number(number)
    }
  }

  @inline(__always)
  mutating func execute(_ instruction: ArithmeticInstruction, _ heap: inout JSHeap) {
    switch instruction {
    case .add(let destination, let left, let right):
      heap[register: base + Int(destination)] = add(
        heap[register: base + Int(left)], heap[register: base + Int(right)])
    case .lessThan(let destination, let left, let right):
      heap[register: base + Int(destination)] = lessThan(
        heap[register: base + Int(left)], heap[register: base + Int(right)])
    }
  }

  @inline(__always)
  mutating func execute(_ instruction: ControlInstruction, _ heap: inout JSHeap) -> JSValue? {
    switch instruction {
    case .jumpIfFalse(let condition, let target):
      if heap[register: base + Int(condition)] == .false { position = Int(target) - 1 }
    case .jump(let target): position = Int(target) - 1
    case .halt(let result): return heap[register: base + Int(result)]
    }
    return nil
  }
}
