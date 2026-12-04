import JSHeap

/// The register machine with fixed-width instructions: an opcode byte and
/// three 16-bit operands in 8 bytes, with numbers in a constant pool, as C
/// interpreters encode them.
struct WordInstruction {
  enum Opcode: UInt8 {
    case loadConstant, add, lessThan, jumpIfFalse, jump, halt
  }

  var opcode: Opcode
  var first: UInt16 = 0
  var second: UInt16 = 0
  var third: UInt16 = 0
}

enum WordRegisterMachine {
  static let constants: [Double] = [0, 1]

  static func sumProgram() -> [WordInstruction] {
    [
      .init(opcode: .loadConstant, first: 0, second: 0),
      .init(opcode: .loadConstant, first: 1, second: 0),
      .init(opcode: .loadConstant, first: 3, second: 1),
      .init(opcode: .lessThan, first: 4, second: 1, third: 2),
      .init(opcode: .jumpIfFalse, first: 4, second: 8),
      .init(opcode: .add, first: 0, second: 0, third: 1),
      .init(opcode: .add, first: 1, second: 1, third: 3),
      .init(opcode: .jump, first: 3),
      .init(opcode: .halt, first: 0),
    ]
  }

  static func run(_ code: [WordInstruction], heap: inout JSHeap, base: Int) -> JSValue {
    var position = 0
    while true {
      let instruction = code[position]
      let first = base + Int(instruction.first)
      let second = base + Int(instruction.second)
      let third = base + Int(instruction.third)
      switch instruction.opcode {
      case .loadConstant: heap[register: first] = .number(constants[Int(instruction.second)])
      case .add: heap[register: first] = add(heap[register: second], heap[register: third])
      case .lessThan:
        heap[register: first] = lessThan(heap[register: second], heap[register: third])
      case .jumpIfFalse:
        if heap[register: first] == .false { position = Int(instruction.second) - 1 }
      case .jump: position = Int(instruction.first) - 1
      case .halt: return heap[register: first]
      }
      position += 1
    }
  }
}
