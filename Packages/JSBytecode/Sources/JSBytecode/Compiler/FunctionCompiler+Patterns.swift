import JSParser

/// Binding and assignment patterns: BindingInitialization and
/// DestructuringAssignmentEvaluation (8.6.2, 13.15.5).
extension FunctionCompiler {
  /// Gives the targets of `pattern` their parts of `value`. The value's
  /// register may be overwritten.
  mutating func bindPattern(_ pattern: JSNodeID, from value: Register, mode: WriteMode)
    throws(JSCompileError)
  {
    switch tree[pattern].kind {
    case .identifier: try assignIdentifier(pattern, from: value, mode: mode)
    case .parenthesizedExpression(let inner): try bindPattern(inner, from: value, mode: mode)
    // A call only as the head of a sloppy `for-in` or `for-of`, which the
    // parser accepts there and the target throws for.
    case .callExpression, .memberExpression:
      let mark = nextRegister
      let target = try evaluateTarget(pattern)
      try writeTarget(target, from: value, mode: mode)
      release(to: mark)
    case .assignmentPattern(let left, let right):
      let skip = emitJump { .jumpIfNotUndefined(value, $0) }
      try compileValue(right, named: namingName(of: left), into: value)
      bind(skip, to: here)
      try bindPattern(left, from: value, mode: mode)
    case .objectPattern(let properties): try bindObjectPattern(properties, from: value, mode: mode)
    case .arrayPattern(let elements): try bindArrayPattern(elements, from: value, mode: mode)
    default: throw error("Invalid destructuring target", at: pattern)
    }
  }

  /// Evaluates the object and key of `element`'s target when the target is
  /// a property reference, before its value is read: 13.15.5.5 and
  /// 13.15.5.6 evaluate a DestructuringAssignmentTarget that is not a
  /// pattern first. An identifier a `with` may intercept is resolved
  /// first too, as ResolveBinding is the first step of SingleNameBinding
  /// (8.6.3, 14.3.3.3) and of the assignment forms. Nil for any other
  /// target.
  private mutating func evaluateReference(of element: JSNodeID) throws(JSCompileError)
    -> AssignmentTarget?
  {
    var target = element
    if case .assignmentPattern(let left, _) = tree[element].kind { target = left }
    while case .parenthesizedExpression(let inner) = tree[target].kind { target = inner }
    switch tree[target].kind {
    case .memberExpression: return try evaluateTarget(target)
    case .identifier:
      guard try withScopes(of: target) != nil else { return nil }
      return try evaluateTarget(target)
    default: return nil
    }
  }

  /// Gives `element` its part of the source, writing to `reference` when
  /// its target was evaluated first, after applying any default.
  private mutating func bindElement(
    _ element: JSNodeID,
    from value: Register,
    reference: AssignmentTarget?,
    mode: WriteMode
  ) throws(JSCompileError) {
    guard let reference else { return try bindPattern(element, from: value, mode: mode) }
    if case .assignmentPattern(let left, let right) = tree[element].kind {
      let skip = emitJump { .jumpIfNotUndefined(value, $0) }
      try compileValue(right, named: namingName(of: left), into: value)
      bind(skip, to: here)
    }
    try writeTarget(reference, from: value, mode: mode)
  }

  private mutating func bindObjectPattern(
    _ properties: JSNodeList,
    from value: Register,
    mode: WriteMode
  ) throws(JSCompileError) {
    let mark = nextRegister
    let coercible = emitJump { .jumpIfNotNullish(value, $0) }
    emit(.toObject(allocate(), value))
    bind(coercible, to: here)
    let items = Array(tree[properties])
    let keyCount = items.count - (items.last.map { Self.isRest(tree[$0].kind) ? 1 : 0 } ?? 0)
    let keys = allocate(keyCount)
    for (offset, item) in items.enumerated() {
      let part = nextRegister
      switch tree[item].kind {
      case .property(let key, let target, _, let flags):
        let keyRegister = keys.advanced(by: offset)
        let fixedKey = flags.contains(.computed) ? nil : staticKey(key)
        try compilePropertyKey(key, fixedKey: fixedKey, into: keyRegister)
        let reference = try evaluateReference(of: target)
        let element = allocate()
        emit(.getIndexed(element, value, keyRegister))
        try bindElement(target, from: element, reference: reference, mode: mode)
      case .restElement(let target):
        let reference = try evaluateReference(of: target)
        let rest = allocate()
        emit(.newObject(rest))
        emit(.copyDataProperties(rest, value, keys, UInt16(keyCount)))
        try bindElement(target, from: rest, reference: reference, mode: mode)
      default: throw error("Unexpected object pattern member", at: item)
      }
      release(to: part)
    }
    release(to: mark)
  }

  /// An array pattern iterates its value. If binding an element throws,
  /// the iterator is closed and the exception goes on.
  private mutating func bindArrayPattern(
    _ elements: JSNodeList,
    from value: Register,
    mode: WriteMode
  ) throws(JSCompileError) {
    let mark = nextRegister
    let record = allocate(3)
    let exception = allocate()
    emit(.getIterator(record, value))
    let start = here
    // A generator resumed with `return` at a `yield` in an element closes
    // the iterator on its way out.
    controls.append(ControlEntry(kind: .iterator(record, isAsync: false)))
    for element in tree[elements] {
      let part = nextRegister
      let item = allocate()
      switch tree[element].kind {
      case .elision:
        let next = emitJump { .iteratorStep(item, record, $0) }
        bind(next, to: here)
      case .restElement(let target):
        let reference = try evaluateReference(of: target)
        emit(.iteratorRest(item, record))
        try bindElement(target, from: item, reference: reference, mode: mode)
      default:
        let reference = try evaluateReference(of: element)
        emit(.loadUndefined(item))
        let next = emitJump { .iteratorStep(item, record, $0) }
        bind(next, to: here)
        try bindElement(element, from: item, reference: reference, mode: mode)
      }
      release(to: part)
    }
    controls.removeLast()
    let end = here
    emit(.iteratorClose(record, false))
    let toEnd = emitJump { .jump($0) }
    code.handlers.append(
      ExceptionHandler(
        start: start.position, end: end.position, handler: here, register: exception))
    emit(.iteratorClose(record, true))
    emit(.throw(exception))
    bind(toEnd, to: here)
    release(to: mark)
  }
}
