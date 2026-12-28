import JSLexer

/// Parses the source text of a Script or a Module into a `JSSyntaxTree`.
///
/// It implements the syntactic grammar of ECMA-262 and its early errors, driving a `JSLexer` with
/// the goal symbol each position calls for.
public struct JSParser {
  /// Whether the source is a Script or a Module.
  public let sourceType: JSSourceType

  /// The lexer, positioned just after `token`.
  var lexer: JSLexer

  /// The lexer as it was before `token` was scanned, to scan it again under another goal symbol.
  var lexerBeforeToken: JSLexer

  /// The token the parser is looking at.
  var token = JSToken(
    kind: .endOfFile,
    start: JSSourcePosition(utf8Offset: 0, line: 1, utf8Column: 0),
    endOffset: 0,
    isPrecededByLineTerminator: false
  )

  /// Where the token before `token` ended: the end of a node that was just completed.
  var previousEndOffset = 0

  var tree = JSSyntaxTree()

  var nameIDs: [String: JSNameID] = [:]

  /// Children of the lists being built, innermost last. A list takes its items off the end.
  var scratch: [JSNodeID] = []

  var context: JSParserContext = []

  var cover = JSCoverState()

  /// The offset at which an AssignmentExpression starts: the one place an arrow function may start.
  var arrowAllowedOffset = -1

  /// Where the last `yield` expression of the current function started.
  var lastYieldOffset = -1

  /// Where the last `await` expression of the current function started.
  var lastAwaitOffset = -1

  /// Where the last identifier named `await` of the current function was.
  var lastAwaitIdentifierOffset = -1

  var scopes: [JSParserScope] = []

  var labels: [JSParserLabel] = []

  /// How many enclosing statements of the current function `break` can leave.
  var breakableDepth = 0

  /// How many enclosing statements of the current function `continue` can continue.
  var iterationDepth = 0

  /// The number of scopes while the statements directly in a `switch` case are parsed, or -1.
  var switchCaseScopeDepth = -1

  var classes: [JSParserClassState] = []

  var module = JSParserModuleState()

  let wellKnownNames: JSWellKnownNames

  /// The lowest stack address the parser may reach: see `checkStackDepth()`.
  var stackLimitAddress: UInt = 0

  /// For direct eval code, what its caller allows; nil otherwise.
  let evalOptions: JSEvalOptions?

  /// Creates a parser for `source`, which is direct eval code if
  /// `evalOptions` is given.
  public init(source: String, sourceType: JSSourceType, evalOptions: JSEvalOptions? = nil) {
    self.init(
      lexer: JSLexer(source: source, sourceType: sourceType), evalOptions: evalOptions)
  }

  /// Creates a parser for source given as UTF-16 code units, which may hold lone surrogates: the
  /// source of `eval` and of a function made at run time. Offsets count the bytes of its
  /// generalized UTF-8, in which a lone surrogate takes three bytes, as U+FFFD does in UTF-8.
  public init(
    codeUnits: some Collection<UInt16>,
    sourceType: JSSourceType,
    evalOptions: JSEvalOptions? = nil
  ) {
    self.init(
      lexer: JSLexer(codeUnits: codeUnits, sourceType: sourceType), evalOptions: evalOptions)
  }

  private init(lexer: JSLexer, evalOptions: JSEvalOptions?) {
    self.sourceType = lexer.sourceType
    self.evalOptions = evalOptions
    self.lexer = lexer
    lexerBeforeToken = lexer
    var tree = JSSyntaxTree()
    var nameIDs: [String: JSNameID] = [:]
    wellKnownNames = JSWellKnownNames { name in
      let nameID = tree.appendName(name)
      nameIDs[name] = nameID
      return nameID
    }
    self.tree = tree
    self.nameIDs = nameIDs
  }

  /// Parses the whole source.
  ///
  /// - Throws: `JSSyntaxError` for the first error found, lexical errors and early errors included.
  public func parse() throws(JSSyntaxError) -> JSSyntaxTree {
    var parser = self
    parser.stackLimitAddress = Self.stackLimitAddress()
    return try parser.parseProgram()
  }
}

/// Names the early errors ask about, interned once.
struct JSWellKnownNames {
  let arguments: JSNameID
  let await: JSNameID
  let constructor: JSNameID
  let defaultExport: JSNameID
  let eval: JSNameID
  let proto: JSNameID
  let prototype: JSNameID

  init(intern: (String) -> JSNameID) {
    arguments = intern("arguments")
    self.await = intern("await")
    constructor = intern("constructor")
    defaultExport = intern("default")
    eval = intern("eval")
    proto = intern("__proto__")
    prototype = intern("prototype")
  }
}
