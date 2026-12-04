/// A pattern compiled to instructions, with what the backtracker needs to size its state.
struct CompiledProgram: Sendable {
  let instructions: [Instruction]
  let loopCount: Int
  let captureCount: Int
  let isUnicodeMode: Bool

  init(pattern: JSRegExpPattern) {
    var compiler = ProgramCompiler(pattern: pattern)
    compiler.compile()
    instructions = compiler.instructions
    loopCount = compiler.loopCount
    captureCount = pattern.captureCount
    isUnicodeMode = pattern.flags.isUnicodeMode
  }
}
