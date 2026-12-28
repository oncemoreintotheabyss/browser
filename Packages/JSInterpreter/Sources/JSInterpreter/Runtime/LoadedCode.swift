import JSBytecode
import JSHeap
import JSNumerics

/// A code block made ready to run in one realm: its constants as heap
/// values and its names as property keys, both kept alive for good, and its
/// nested functions as code numbers.
///
/// A class, so that reading it on every call costs one reference count
/// rather than a copy of every array in the code block.
final class LoadedCode {
  let block: CodeBlock
  let instructions: [Instruction]
  let constants: [JSValue]
  let names: [PropertyKey]
  let functions: [Int]
  /// The cache of instruction `n` is `caches[cacheBase + n]`.
  let cacheBase: Int
  let realm: UInt32
  /// The key of the Script or Module the code is part of ([[ScriptOrModule]]),
  /// which `import()` resolves specifiers against; empty for none.
  var referrer = ""
  let registerCount: Int
  let parameterCount: Int
  let isStrict: Bool
  /// The strict instructions of sloppy code: its classes'.
  let strictRanges: [InstructionRange]
  let usesThis: Bool
  let isConstructor: Bool
  /// A derived class's constructor: `super()` binds its `this`.
  let isDerived: Bool
  /// An arrow function or direct eval code in a derived class's
  /// constructor: its lexical `this` is the constructor's this cell.
  let sharesThis: Bool
  /// An async function, arrow function, or method.
  let isAsync: Bool
  let kind: FunctionKind
  /// The function's `name` when known at compile time, made once.
  var name: JSValue = .undefined
  /// The template object of each tagged template site run so far, kept
  /// alive for good: the realm's [[TemplateMap]], keyed by site.
  var templateObjects: [UInt32: JSObject] = [:]

  init(
    block: CodeBlock, constants: [JSValue], names: [PropertyKey], functions: [Int], cacheBase: Int,
    realm: UInt32
  ) {
    self.block = block
    instructions = block.instructions
    self.constants = constants
    self.names = names
    self.functions = functions
    self.cacheBase = cacheBase
    self.realm = realm
    registerCount = block.registerCount
    parameterCount = block.parameterCount
    isStrict = block.flags.contains(.strict)
    strictRanges = block.strictRanges
    usesThis = block.flags.contains(.usesThis)
    isConstructor = block.flags.contains(.constructor)
    isDerived = block.flags.contains(.derived)
    sharesThis = block.flags.contains(.sharesThis)
    isAsync = block.flags.contains(.async)
    kind = block.kind
  }
}

extension JSRuntime {
  /// Loads a code block and every function in it, as part of the Script or
  /// Module with the key `referrer`. Returns its code number.
  mutating func load(_ block: CodeBlock, realm: UInt32, referrer: String) -> Int {
    let functions = block.functions.map { load($0, realm: realm, referrer: referrer) }
    var constants: [JSValue] = []
    for constant in block.constants {
      switch constant {
      case .number(let number): constants.append(.number(number))
      case .string(let units):
        let string = JSValue.string(heap.makeString(units))
        _ = heap.makePersistentRoot(string)
        constants.append(string)
      case .bigInt(let digits, let radix):
        // The lexer checked the digits, so they always have a value.
        let value = bigIntLiteralValue(digits.utf16, radix: radix) ?? .zero
        let bigInt = JSValue.bigInt(heap.makeBigInt(value))
        _ = heap.makePersistentRoot(bigInt)
        constants.append(bigInt)
      }
    }
    var names: [PropertyKey] = []
    for units in block.names {
      let key = heap.propertyKey(heap.makeString(units))
      if key.arrayIndex == nil { _ = heap.makePersistentRoot(heap.value(of: key)) }
      names.append(key)
    }
    let cacheBase = caches.count
    caches.append(contentsOf: repeatElement(nil, count: block.instructions.count))
    let code = LoadedCode(
      block: block, constants: constants, names: names, functions: functions,
      cacheBase: cacheBase, realm: realm)
    code.referrer = referrer
    code.name = .string(heap.makeString(block.name))
    _ = heap.makePersistentRoot(code.name)
    codes.append(code)
    return codes.count - 1
  }
}
