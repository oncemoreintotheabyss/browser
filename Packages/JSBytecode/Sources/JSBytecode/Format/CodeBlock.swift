/// The compiled code of one Script or function: its instructions and the
/// tables they index.
///
/// A code block is plain data, `Sendable`, and knows nothing of any heap:
/// strings and names are UTF-16 code units, which the interpreter turns into
/// heap strings and property keys when it loads the code. Nested functions
/// are code blocks of their own in `functions`.
public struct CodeBlock: Hashable, Sendable {
  public var kind: FunctionKind
  /// The function's name as SetFunctionName would give it, when it is known
  /// at compile time; empty otherwise.
  public var name: [UInt16]
  /// The function's [[SourceText]]; nil for a Script, a Module, eval code,
  /// and a class's field initializers and static blocks, whose source text
  /// no script can ask for.
  public var sourceText: SourceText?
  public var flags: CodeFlags
  /// ExpectedArgumentCount: the function's `length`.
  public var length: Int
  /// How many argument registers the frame starts with, from
  /// `Register.firstArgument`: one per formal parameter before a rest
  /// parameter.
  public var parameterCount: Int
  /// How many registers a frame needs, the callee, `this`, and the
  /// arguments included.
  public var registerCount: Int
  public var instructions: [Instruction]
  public var constants: [Constant]
  /// Identifiers and property names, as UTF-16 code units.
  public var names: [[UInt16]]
  /// The strings of each tagged template, one per site.
  public var templates: [TemplateStrings]
  public var functions: [CodeBlock]
  /// Innermost first, so the first handler that covers a position is the
  /// one to use.
  public var handlers: [ExceptionHandler]
  /// The instructions that are strict mode code in sloppy mode code: a
  /// class's, whose every part is strict, compiled into the code around
  /// it. Empty when `flags` has `strict`.
  public var strictRanges: [InstructionRange]
  public var lineTable: LineTable
  /// Where the interpreter puts the arguments object when the frame starts.
  public var argumentsRegister: Register?
  /// Where the interpreter puts the array of the arguments past
  /// `parameterCount` when the frame starts.
  public var restRegister: Register?
  /// For a derived class's constructor with arrow functions or direct eval
  /// code inside that use `this`: the register where the interpreter keeps
  /// the cell of its `this` binding, which they share. It starts undefined.
  public var thisCellRegister: Register?
  /// The names a Script declares at its top level.
  public var globals: GlobalDeclarations
  /// What each `directEval` instruction's code can see.
  public var directEvalSites: [DirectEvalSite]
  /// A Module's imports, exports, and environment; nil for anything else.
  public var module: ModuleDeclarations?

  public init(kind: FunctionKind) {
    self.kind = kind
    name = []
    flags = []
    length = 0
    parameterCount = 0
    registerCount = 2
    instructions = []
    constants = []
    names = []
    templates = []
    functions = []
    handlers = []
    strictRanges = []
    lineTable = LineTable()
    globals = GlobalDeclarations()
    directEvalSites = []
  }
}

/// What a code block is the body of.
public enum FunctionKind: String, Hashable, Sendable {
  case script
  /// A function declaration or expression.
  case normal
  case arrow
  /// A method of an object literal.
  case method
  case getter
  case setter
  /// A class's constructor: callable only with `new`.
  case classConstructor
  /// A generator function or method: a call returns a generator.
  case generator
}

public struct CodeFlags: OptionSet, Hashable, Sendable {
  public let rawValue: UInt8

  public init(rawValue: UInt8) {
    self.rawValue = rawValue
  }

  public static let strict = Self(rawValue: 1 << 0)
  /// The function has [[Construct]].
  public static let constructor = Self(rawValue: 1 << 1)
  /// The function's code uses `this` (or an arrow function inside it does),
  /// so a sloppy mode call must compute it.
  public static let usesThis = Self(rawValue: 1 << 2)
  /// A derived class's constructor: `this` is bound by `super()`.
  public static let derived = Self(rawValue: 1 << 3)
  /// An async function, arrow function, or method: a call returns a
  /// promise.
  public static let async = Self(rawValue: 1 << 4)
  /// The arguments object is a mapped one (a sloppy mode function with
  /// simple parameters), whose indices `mapArgument` maps to parameters.
  public static let mappedArguments = Self(rawValue: 1 << 5)
  /// An arrow function or direct eval code in a derived class's constructor
  /// that uses `this`: its `this` is the constructor's binding, in the cell
  /// of the constructor's `thisCellRegister`, so a `super()` before or
  /// after it was made binds it.
  public static let sharesThis = Self(rawValue: 1 << 6)
}

/// A range of instructions whose exceptions go to `handler`, with the
/// thrown value in `register`.
public struct ExceptionHandler: Hashable, Sendable {
  /// The first instruction covered.
  public var start: UInt32
  /// The instruction just past the last one covered.
  public var end: UInt32
  public var handler: Label
  public var register: Register

  public init(start: UInt32, end: UInt32, handler: Label, register: Register) {
    self.start = start
    self.end = end
    self.handler = handler
    self.register = register
  }
}

/// The names a Script declares at its top level, which
/// GlobalDeclarationInstantiation checks and creates before the script runs.
/// For indirect eval code, only its `var` and function names, which
/// EvalDeclarationInstantiation creates as deletable bindings of the global
/// object; its lexical declarations are the eval's own.
///
/// ECMA-262 section 16.1.7: <https://tc39.es/ecma262/#sec-globaldeclarationinstantiation>
/// ECMA-262 section 19.2.1.3: <https://tc39.es/ecma262/#sec-evaldeclarationinstantiation>
public struct GlobalDeclarations: Hashable, Sendable {
  /// Whether these are indirect eval code's: bindings are configurable, and
  /// a `var` name a global lexical declaration has is a SyntaxError.
  public var isEval = false
  /// `var` names, functions excluded.
  public var variables: [NameIndex] = []
  /// Functions declared at the top level, each once.
  public var functions: [NameIndex] = []
  /// `let`, `const`, and `class` names, with whether each is constant.
  public var lexicals: [LexicalDeclaration] = []

  public init() {}

  public var isEmpty: Bool { variables.isEmpty && functions.isEmpty && lexicals.isEmpty }
}

public struct LexicalDeclaration: Hashable, Sendable {
  public var name: NameIndex
  public var isConstant: Bool

  public init(name: NameIndex, isConstant: Bool) {
    self.name = name
    self.isConstant = isConstant
  }
}
