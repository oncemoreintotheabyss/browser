import JSBytecode
import JSHeap

/// ShadowRealm: a realm of its own, which code in it and code outside can
/// exchange only primitives and wrapped functions with.
///
/// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-shadowrealm-objects>
extension JSRuntime {
  mutating func installShadowRealmBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.shadowRealmPrototype] = prototype
    defineConstructor(
      "ShadowRealm", 0, prototype: prototype, context, Self.shadowRealmConstructor)
    defineMethod(prototype, "evaluate", 1, context, Self.shadowRealmEvaluate)
    defineMethod(prototype, "importValue", 2, context, Self.shadowRealmImportValue)
    defineToStringTag(prototype, "ShadowRealm")
  }

  /// ShadowRealm ( ): a new realm, with its own intrinsics and global
  /// object.
  ///
  /// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-shadowrealm>
  static func shadowRealmConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor ShadowRealm requires 'new'")
    }
    let prototype = try runtime.prototype(from: call.newTarget) { $0[.shadowRealmPrototype] }
    let realm = runtime.addRealm()
    return .object(
      runtime.makeObject(
        prototype: prototype, slots: .shadowRealm, values: [.number(Double(realm))]))
  }

  /// ShadowRealm.prototype.evaluate ( sourceText ).
  ///
  /// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-shadowrealm.prototype.evaluate>
  static func shadowRealmEvaluate(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let evalRealm = try runtime.thisShadowRealm(call, "evaluate")
    guard let source = runtime.argument(call, 0).string else {
      throw runtime.makeError(.typeError, "ShadowRealm.prototype.evaluate needs a string")
    }
    return try runtime.performShadowRealmEval(
      runtime.heap.repairedSwiftString(of: source), callerRealm: runtime.currentRealmIndex,
      evalRealm: evalRealm)
  }

  /// PerformShadowRealmEval: the Script run in the ShadowRealm's realm,
  /// whose value comes out wrapped; whatever it throws comes out as a
  /// TypeError of the caller's realm.
  ///
  /// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-performshadowrealmeval>
  mutating func performShadowRealmEval(_ source: String, callerRealm: Int, evalRealm: Int)
    throws(JSThrow) -> JSValue
  {
    let code: CodeBlock
    do {
      code = try Self.compile(source)
    } catch {
      switch error {
      case .syntax(let message): throw makeError(.syntaxError, message)
      default: throw makeError(.error, "ShadowRealm.prototype.evaluate: \(error)")
      }
    }
    let result: JSValue
    do {
      result = try runNested(code, realm: evalRealm)
    } catch {
      if isInterrupted { throw error }
      throw makeError(.typeError, "The ShadowRealm's code threw")
    }
    return try wrappedValue(result, in: callerRealm)
  }

  /// ValidateShadowRealmObject: the number of the ShadowRealm's realm.
  ///
  /// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-validateshadowrealmobject>
  mutating func thisShadowRealm(_ call: HostCall, _ method: String) throws(JSThrow) -> Int {
    guard let realm = slotValue(of: call.this, .shadowRealm)?.number else {
      throw makeError(
        .typeError, "ShadowRealm.prototype.\(method) called on an incompatible receiver")
    }
    return Int(realm)
  }
}
