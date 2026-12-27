/// One instruction of the register machine.
///
/// Operands name registers of the running frame, labels, and indices into
/// the code's tables. The destination register comes first. Every payload
/// fits in 8 bytes, so an instruction is 12 bytes in an array.
///
/// The ECMA-262 operation each instruction performs is named on its case;
/// the interpreter cites the sections.
public enum Instruction: Hashable, Sendable {
  // MARK: Values

  case move(Register, Register)
  case loadConstant(Register, ConstantIndex)
  case loadInteger(Register, Int32)
  case loadUndefined(Register)
  case loadNull(Register)
  case loadBoolean(Register, Bool)
  /// A binding in its temporal dead zone.
  case loadEmpty(Register)
  /// The `new.target` of the frame.
  case loadNewTarget(Register)
  /// The `import.meta` object of the running module, made the first time.
  case loadImportMeta(Register)
  /// `import(specifier, options)`: destination, specifier, options (all
  /// evaluated); the destination gets the promise of the module's namespace.
  case importCall(Register, Register, Register)
  /// `import.defer(specifier, options)`: as `importCall`, for the deferred
  /// namespace, evaluating only the module's asynchronous dependencies.
  case importDeferCall(Register, Register, Register)
  /// `import.source(specifier)`: destination, specifier (evaluated); the
  /// destination gets the promise of the module's source object.
  case importSourceCall(Register, Register)
  /// The callee's [[Environment]].
  case loadClosureEnvironment(Register)
  /// Throws a ReferenceError naming the binding if the register is empty.
  case checkInitialized(Register, NameIndex)
  /// GetBindingValue of a Module's import binding: the register holds the
  /// binding's slot, a cell naming the exporting module's environment and
  /// slot; replaces it with that binding's value, or throws a ReferenceError
  /// naming the binding if it is uninitialized.
  case getImport(Register, NameIndex)

  // MARK: Operators

  case add(Register, Register, Register)
  case subtract(Register, Register, Register)
  case multiply(Register, Register, Register)
  case divide(Register, Register, Register)
  case remainder(Register, Register, Register)
  case exponentiate(Register, Register, Register)
  case leftShift(Register, Register, Register)
  case signedRightShift(Register, Register, Register)
  case unsignedRightShift(Register, Register, Register)
  case bitwiseAnd(Register, Register, Register)
  case bitwiseOr(Register, Register, Register)
  case bitwiseXor(Register, Register, Register)
  case equal(Register, Register, Register)
  case notEqual(Register, Register, Register)
  case strictEqual(Register, Register, Register)
  case strictNotEqual(Register, Register, Register)
  case lessThan(Register, Register, Register)
  case lessThanOrEqual(Register, Register, Register)
  case greaterThan(Register, Register, Register)
  case greaterThanOrEqual(Register, Register, Register)
  case instanceOf(Register, Register, Register)
  /// `key in object`: destination, key, object.
  case hasProperty(Register, Register, Register)
  case negate(Register, Register)
  case bitwiseNot(Register, Register)
  case logicalNot(Register, Register)
  case typeOf(Register, Register)
  /// ToNumeric: the old value of `x++`, a Number or a BigInt.
  case toNumeric(Register, Register)
  /// ToNumber: unary `+`, which throws for a BigInt.
  case toNumber(Register, Register)
  case increment(Register, Register)
  case decrement(Register, Register)
  case toPropertyKey(Register, Register)
  /// The key of a property reference that is read and then written
  /// (`a[k] += 1`), converted once: GetValue's TypeError for an undefined
  /// or null base, then ToPropertyKey. Destination, key, base.
  case toReferenceKey(Register, Register, Register)
  /// ToString, for template literals.
  case toString(Register, Register)
  /// ToObject, which throws a TypeError for undefined and null.
  case toObject(Register, Register)

  // MARK: Control

  case jump(Label)
  case jumpIfTrue(Register, Label)
  case jumpIfFalse(Register, Label)
  case jumpIfNullish(Register, Label)
  case jumpIfNotNullish(Register, Label)
  case jumpIfUndefined(Register, Label)
  case jumpIfNotUndefined(Register, Label)
  case `return`(Register)
  case `throw`(Register)
  /// Throws a TypeError: an assignment to a `const` or a strict mode
  /// assignment to a function expression's name.
  case throwConstantAssignment(NameIndex)
  /// Throws a TypeError whose message is the string constant.
  case throwTypeError(ConstantIndex)
  /// Throws a ReferenceError whose message is the string constant.
  case throwReferenceError(ConstantIndex)
  case nop

  // MARK: Environments

  /// A new environment: destination, the parent's register (undefined for
  /// none), and the slot count. Its slots start empty.
  case createEnvironment(Register, Register, UInt16)
  /// Replaces the environment in the register with a copy.
  case copyEnvironment(Register)
  /// Destination, environment, how many parents to go up, slot.
  case getSlot(Register, Register, UInt16, UInt16)
  /// Environment, how many parents to go up, slot, value.
  case setSlot(Register, UInt16, UInt16, Register)
  /// Maps an index of a mapped arguments object to the slot of the
  /// parameter it aliases (CreateMappedArgumentsObject's [[ParameterMap]]):
  /// arguments object, index, environment, slot. An index past the
  /// arguments passed stays unmapped.
  case mapArgument(Register, UInt16, Register, UInt16)
  /// HasBinding of a `with` statement's object environment, @@unscopables
  /// included: destination, object, name. The object goes in the
  /// destination if the binding is there; otherwise the destination keeps
  /// its value.
  case resolveWithBinding(Register, Register, NameIndex)
  /// GetBindingValue of a `with` statement's object: destination, object, name.
  case getWithBinding(Register, Register, NameIndex)
  /// SetMutableBinding of a `with` statement's object: object, name, value.
  case setWithBinding(Register, NameIndex, Register)
  /// The eval variables object of a function with a sloppy direct eval:
  /// destination, environment, how many parents to go up, slot. Made (with
  /// no prototype) and stored in the slot the first time.
  case evalVariables(Register, Register, UInt16, UInt16)
  /// EvalDeclarationInstantiation's CreateMutableBinding(name, true) and InitializeBinding to
  /// undefined in an eval variables object, unless it has the name already: object, name.
  case declareEvalVariable(Register, NameIndex)

  // MARK: Globals

  /// GlobalDeclarationInstantiation for the script's declarations.
  case declareGlobals
  /// ResolveBinding and GetValue for a name no scope declares.
  case getGlobal(Register, NameIndex)
  /// The same, but undefined for an unresolvable name: `typeof name`.
  case getGlobalOrUndefined(Register, NameIndex)
  /// HasBinding of the global environment, before a strict assignment's value: destination, name.
  case hasGlobalBinding(Register, NameIndex)
  /// PutValue to a name no scope declares.
  case setGlobal(NameIndex, Register)
  /// InitializeBinding of a script's `let`, `const`, or `class`.
  case initializeGlobalLexical(NameIndex, Register)
  /// CreateGlobalFunctionBinding.
  case defineGlobalFunction(NameIndex, Register)
  /// `delete name` for a name no scope declares.
  case deleteGlobal(Register, NameIndex)

  // MARK: Properties

  case getProperty(Register, Register, NameIndex)
  /// Destination, object, key.
  case getIndexed(Register, Register, Register)
  /// Object, name, value.
  case setProperty(Register, NameIndex, Register)
  /// Object, key, value.
  case setIndexed(Register, Register, Register)
  case deleteProperty(Register, Register, NameIndex)
  case deleteIndexed(Register, Register, Register)

  // MARK: Literals

  case newObject(Register)
  case newArray(Register)
  /// CreateDataPropertyOrThrow: object, name, value.
  case defineField(Register, NameIndex, Register)
  /// CreateDataPropertyOrThrow: object, key, value.
  case defineIndexedField(Register, Register, Register)
  /// Object, key, getter function.
  case defineGetter(Register, Register, Register)
  /// Object, key, setter function.
  case defineSetter(Register, Register, Register)
  /// `__proto__: value` in an object literal.
  case setPrototypeFromLiteral(Register, Register)
  /// CopyDataProperties: target, source, the first of the keys to leave
  /// out, and their count. `{ ...source }` and `{ a, ...rest } = source`.
  case copyDataProperties(Register, Register, Register, UInt16)
  /// Appends the value at the array's length.
  case appendElement(Register, Register)
  /// Adds a hole: increments the array's length.
  case appendHole(Register)
  /// Appends every value an iterable produces. `[...iterable]`.
  case appendSpread(Register, Register)
  /// A RegExp object: destination, pattern, flags.
  case newRegularExpression(Register, ConstantIndex, ConstantIndex)
  /// GetTemplateObject: destination, and the site's index in the code's
  /// `templates`. Each site makes its object once.
  case getTemplateObject(Register, UInt32)

  // MARK: Functions

  /// A new function object: destination, its code, and the environment it
  /// closes over.
  case createClosure(Register, FunctionIndex, Register)
  /// SetFunctionName with a computed key: function, key.
  case setFunctionName(Register, Register)
  /// MakeMethod: function, home object.
  case setHomeObject(Register, Register)
  /// Destination, the first of the callee, `this`, and the arguments, and
  /// the argument count.
  case call(Register, Register, UInt16)
  /// A `call` in tail position in strict code, followed by a `return` of
  /// its destination (PrepareForTailCall): the callee may take the
  /// caller's frame, and then returns to the caller's caller. Same operands.
  case tailCall(Register, Register, UInt16)
  /// The same, with the arguments in an array in the first argument's place.
  case callWithSpread(Register, Register)
  /// A `call` written `eval(...)`: if the callee is the realm's %eval%, a
  /// direct eval (PerformEval with `direct` true) of the first argument in
  /// the scope the site describes. Operands as `call`, then the site.
  case directEval(Register, Register, UInt16, DirectEvalSiteIndex)
  /// The same with spread arguments: operands as `callWithSpread`, then
  /// the site. Never in tail position.
  case directEvalWithSpread(Register, Register, DirectEvalSiteIndex)
  /// Destination, the first of the constructor, an unused register, and
  /// the arguments, and the argument count.
  case construct(Register, Register, UInt16)
  case constructWithSpread(Register, Register)

  // MARK: Classes

  /// ClassDefinitionEvaluation's two objects. On entry the register after the first holds the
  /// superclass, or empty for a class without `extends`; the constructor made from the function
  /// goes in the first and its prototype in the one after. The last operand is the environment.
  case createClass(Register, FunctionIndex, Register)
  /// A class method (kind 0), getter (1), or setter (2): object, key,
  /// function, kind. Not enumerable; sets the function's [[HomeObject]].
  case defineClassMethod(Register, Register, Register, UInt8)
  /// Sets a constructor's [[Fields]]: constructor, an array of keys and
  /// initializer functions (undefined for none), in pairs.
  case setClassFields(Register, Register)
  /// InitializeInstanceElements: defines the callee's fields on `this`.
  case initializeFields
  /// GetSuperConstructor, before a `super(...)`'s arguments are evaluated: destination gets the
  /// active function's [[Prototype]].
  case getSuperConstructor(Register)
  /// `super(...)`: destination, the first of three registers before the arguments, which holds
  /// the super constructor, and the argument count. Binds `this` and initializes the fields.
  case superCall(Register, Register, UInt16)
  case superCallWithSpread(Register, Register)
  /// GetSuperBase: the [[Prototype]] of the running method's
  /// [[HomeObject]], an object or null: destination.
  case getSuperBase(Register)
  /// GetValue of a super reference, with `this` as the receiver:
  /// destination, base, key.
  case getSuperProperty(Register, Register, Register)
  /// PutValue of a super reference, with `this` as the receiver: base, key,
  /// value.
  case setSuperProperty(Register, Register, Register)

  // MARK: Private names

  /// NewPrivateName: destination, and its description (`#x`) as a string
  /// constant.
  case newPrivateName(Register, ConstantIndex)
  /// A private method (kind 0), getter (1), or setter (2): home object,
  /// private name, function, kind. Keeps the function in the name and sets
  /// its [[HomeObject]]; `addPrivateElement` gives it to an object.
  case definePrivateMethod(Register, Register, Register, UInt8)
  /// PrivateFieldAdd, or PrivateMethodOrAccessorAdd for the name of a
  /// method or an accessor (the value is then ignored): object, private
  /// name, value.
  case addPrivateElement(Register, Register, Register)
  /// PrivateGet: destination, object, private name.
  case getPrivate(Register, Register, Register)
  /// PrivateSet: object, private name, value.
  case setPrivate(Register, Register, Register)
  /// `#x in object`: destination, private name, object.
  case hasPrivate(Register, Register, Register)

  // MARK: Generators

  /// The end of a generator function's declaration instantiation: makes
  /// the generator object (an async generator for code with the `async`
  /// flag), keeps it in the register, suspends the frame in it, and
  /// returns it to the caller.
  case generatorStart(Register)
  /// `yield`: the first of two registers that receive, on resumption, the
  /// value sent and how (0 next, 1 throw, 2 return); the value yielded; the
  /// generator. In an async generator, the value (already awaited)
  /// completes the oldest request, and the frame suspends only if no other
  /// request is waiting (AsyncGeneratorYield).
  case yield(Register, Register, Register)
  /// `yield` of an inner iterator's result object as it is, for `yield*`:
  /// the same operands as `yield`.
  case yieldDelegate(Register, Register, Register)
  /// One step of `yield*`: destination, and the first of five registers
  /// (the inner iterator record, then the value and mode a resumption
  /// sent, as `yield` receives them). Calls the inner iterator's `next`,
  /// `throw`, or `return` and puts its result in the destination; when the
  /// inner iterator is done (or has no `return` for a return), jumps to the
  /// label with the value in the destination instead.
  case delegateStep(Register, Register, Label)
  /// One step of `yield*` in an async generator: the operands of
  /// `delegateStep`, the record from `getAsyncIterator`. Calls the inner
  /// iterator's `next`, `throw`, or `return` with the value sent and puts
  /// its result, still to be awaited, in the destination; jumps to the
  /// label when the inner iterator has no `throw` or `return` to call.
  case asyncDelegateStep(Register, Register, Label)

  // MARK: Async functions

  /// The start of an async function, before its declaration
  /// instantiation: makes its promise and the record its frame suspends
  /// in, and keeps the record in the register.
  case asyncFunctionStart(Register)
  /// `await`: the first of two registers that receive, on resumption, the
  /// value or reason and how (0 fulfilled, 1 rejected); the value awaited;
  /// the async function's record or the async generator. On the first
  /// `await`, returns the function's promise to its caller.
  case await(Register, Register, Register)
  /// The function's normal end: resolves its promise with the value and
  /// returns the promise. The record, then the value. For an async
  /// generator (the generator in place of the record), completes the
  /// oldest request with the value and `done` true, then the rest of the
  /// queue (AsyncGeneratorStart's steps after the body).
  case asyncFunctionResolve(Register, Register)
  /// The function's abrupt end: rejects its promise with the value and
  /// returns the promise. The record, then the value. For an async
  /// generator, rejects the oldest request's promise, then completes the
  /// rest of the queue.
  case asyncFunctionReject(Register, Register)

  // MARK: Iteration

  /// GetIterator: three registers from the first (iterator, next method,
  /// done), and the iterable.
  case getIterator(Register, Register)
  /// IteratorStepValue: destination, iterator record; jumps to the label
  /// when done.
  case iteratorStep(Register, Register, Label)
  /// IteratorClose, unless the record is done. With true, for a throw
  /// completion: what `return` does or throws is ignored.
  case iteratorClose(Register, Bool)
  /// The rest of an iterator's values, in a new array.
  case iteratorRest(Register, Register)
  /// GetIterator with the async hint, for `for await`: the same operands
  /// as `getIterator`. A sync iterator is wrapped
  /// (CreateAsyncFromSyncIterator).
  case getAsyncIterator(Register, Register)
  /// Calls the record's `next` method with no arguments: destination,
  /// iterator record. The result is not checked; `for await` awaits it
  /// first.
  case iteratorNext(Register, Register)
  /// IteratorComplete and IteratorValue of a result: destination, result;
  /// jumps to the label when it is done. A result that is not an object is
  /// a TypeError.
  case iteratorResultValue(Register, Register, Label)
  /// The start of AsyncIteratorClose, unless the record is done: marks it
  /// done and calls the iterator's `return` method, with the result (still
  /// to be awaited) in the destination. Destination, iterator record;
  /// jumps to the label when there is no `return` method.
  case asyncIteratorReturn(Register, Register, Label)
  /// Throws a TypeError unless the register holds an object: the awaited
  /// result of an async iterator's `return`.
  case throwIfNotObject(Register)
  /// Three registers from the first (the keys, the position, the object),
  /// and the object.
  case forInPrepare(Register, Register)
  /// Destination, the registers of `forInPrepare`; jumps when done.
  case forInNext(Register, Register, Label)

  // MARK: Explicit resource management

  /// NewDisposeCapability: the destination gets a new, empty one.
  case newDisposeCapability(Register)
  /// AddDisposableResource with the sync-dispose hint, for a `using`
  /// declaration: the capability, the value.
  case addDisposableResource(Register, Register)
  /// DisposeResources with a normal completion: the capability. Throws what
  /// disposing throws.
  case disposeResources(Register)
  /// DisposeResources with a throw completion: the capability, the thrown
  /// value. Always throws, the value or a SuppressedError over it.
  case disposeResourcesAfterThrow(Register, Register)
  /// AddDisposableResource with the async-dispose hint, for an `await
  /// using` declaration: the capability, the value.
  case addAsyncDisposableResource(Register, Register)
  /// DisposeResources with a normal completion, for a capability that may
  /// hold async-dispose resources: the destination gets a promise to await,
  /// or undefined if there is nothing to dispose; the capability.
  case disposeResourcesAsync(Register, Register)
  /// DisposeResources with a throw completion, for a capability that may
  /// hold async-dispose resources: the destination gets a promise that
  /// rejects with the value or a SuppressedError over it, to await; the
  /// capability, the thrown value. Throws the value if there is nothing to
  /// dispose.
  case disposeResourcesAsyncAfterThrow(Register, Register, Register)
}
