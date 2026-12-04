import JSHeap

/// WeakRef and FinalizationRegistry objects (ECMA-262 sections 26.1 and
/// 26.2).
extension JSRuntime {
  mutating func installWeakRefBuiltins(_ context: inout RealmContext) {
    let refPrototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(refPrototype))
    context.realm.intrinsics[.weakRefPrototype] = refPrototype
    defineConstructor("WeakRef", 1, prototype: refPrototype, context, Self.weakRefConstructor)
    defineMethod(refPrototype, "deref", 0, context, Self.weakRefDeref)
    defineToStringTag(refPrototype, "WeakRef")
    let registryPrototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(registryPrototype))
    context.realm.intrinsics[.finalizationRegistryPrototype] = registryPrototype
    defineConstructor(
      "FinalizationRegistry", 1, prototype: registryPrototype, context,
      Self.finalizationRegistryConstructor)
    defineMethod(registryPrototype, "register", 2, context, Self.finalizationRegistryRegister)
    defineMethod(registryPrototype, "unregister", 1, context, Self.finalizationRegistryUnregister)
    defineToStringTag(registryPrototype, "FinalizationRegistry")
  }

  /// WeakRef ( target ).
  ///
  /// ECMA-262 section 26.1.1.1: <https://tc39.es/ecma262/#sec-weak-ref-target>
  static func weakRefConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor WeakRef requires 'new'")
    }
    let target = runtime.argument(call, 0)
    guard runtime.canBeHeldWeakly(target) else {
      throw runtime.makeError(.typeError, "WeakRef: invalid target")
    }
    let reference = try runtime.makeCollection(call, .weakRef, "WeakRef") { $0[.weakRefPrototype] }
    runtime.heap.withInternalSlots(of: reference) { $0.ephemerons[target] = .undefined }
    runtime.addToKeptObjects(target)
    return .object(reference)
  }

  /// WeakRef.prototype.deref ( ).
  ///
  /// ECMA-262 section 26.1.3.2: <https://tc39.es/ecma262/#sec-weak-ref.prototype.deref>
  static func weakRefDeref(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue
  {
    let reference = try runtime.thisCollection(call, .weakRef, "WeakRef.prototype.deref")
    guard let target = runtime.heap.internalSlots(of: reference)?.ephemerons.keys.first else {
      return .undefined
    }
    runtime.addToKeptObjects(target)
    return target
  }

  /// AddToKeptObjects ( value ): the target stays alive until the job ends
  /// (ClearKeptObjects, at the end of `run`).
  ///
  /// ECMA-262 section 9.10.4.1: <https://tc39.es/ecma262/#sec-addtokeptobjects>
  mutating func addToKeptObjects(_ value: JSValue) {
    keptObjects.append(heap.makePersistentRoot(value))
  }

  /// ClearKeptObjects ( ): what WeakRefs made or dereferenced during the job
  /// may now die. `run` calls it when a Script finishes.
  ///
  /// ECMA-262 section 9.10.4.2: <https://tc39.es/ecma262/#sec-clear-kept-objects>
  public mutating func clearKeptObjects() {
    for root in keptObjects { heap.releasePersistentRoot(root) }
    keptObjects = []
  }

  /// FinalizationRegistry ( cleanupCallback ).
  ///
  /// ECMA-262 section 26.2.1.1: <https://tc39.es/ecma262/#sec-finalization-registry-cleanup-callback>
  static func finalizationRegistryConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor FinalizationRegistry requires 'new'")
    }
    let callback = try runtime.callableArgument(call, 0, "FinalizationRegistry")
    let registry = try runtime.makeCollection(call, .finalizationRegistry, "FinalizationRegistry") {
      $0[.finalizationRegistryPrototype]
    }
    runtime.heap.withInternalSlots(of: registry) { $0.values = [callback] }
    runtime.finalizationRegistries.append(runtime.heap.makeWeakReference(to: .object(registry)))
    return .object(registry)
  }

  /// FinalizationRegistry.prototype.register ( target, heldValue [ ,
  /// unregisterToken ] ).
  static func finalizationRegistryRegister(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let registry = try runtime.thisCollection(
      call, .finalizationRegistry, "FinalizationRegistry.prototype.register")
    let target = runtime.argument(call, 0)
    let heldValue = runtime.argument(call, 1)
    let token = runtime.argument(call, 2)
    guard runtime.canBeHeldWeakly(target) else {
      throw runtime.makeError(.typeError, "FinalizationRegistry.register: invalid target")
    }
    if runtime.heap.sameValue(target, heldValue) {
      throw runtime.makeError(.typeError, "The target and the held value must differ")
    }
    guard runtime.canBeHeldWeakly(token) || token.isUndefined else {
      throw runtime.makeError(.typeError, "FinalizationRegistry.register: invalid unregister token")
    }
    let cell = WeakCell(target: target, heldValue: heldValue, unregisterToken: token)
    runtime.heap.withInternalSlots(of: registry) { $0.weakCells.append(cell) }
    return .undefined
  }

  /// FinalizationRegistry.prototype.unregister ( unregisterToken ).
  static func finalizationRegistryUnregister(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let registry = try runtime.thisCollection(
      call, .finalizationRegistry, "FinalizationRegistry.prototype.unregister")
    let token = runtime.argument(call, 0)
    guard runtime.canBeHeldWeakly(token) else {
      throw runtime.makeError(.typeError, "FinalizationRegistry.unregister: invalid token")
    }
    let removed = runtime.heap.withInternalSlots(of: registry) { slots in
      let before = slots.weakCells.count
      slots.weakCells.removeAll { $0.unregisterToken == token }
      return slots.weakCells.count != before
    }
    return .boolean(removed ?? false)
  }

  /// Calls each live FinalizationRegistry's cleanup callback once for every
  /// held value whose target a collection found dead: the job
  /// HostEnqueueFinalizationRegistryCleanupJob schedules. The embedder calls
  /// it when it runs such jobs, such as between tasks; an exception in a
  /// callback is reported through `output` and does not stop the others.
  ///
  /// ECMA-262 section 9.13: <https://tc39.es/ecma262/#sec-host-cleanup-finalization-registry>
  public mutating func runFinalizationCleanup() {
    registryLoop: for reference in finalizationRegistries {
      guard let registry = heap.target(of: reference)?.object,
        let slots = heap.internalSlots(of: registry), !slots.finalized.isEmpty
      else { continue registryLoop }
      let scope = heap.openRootScope()
      defer { heap.closeRootScope(scope) }
      _ = heap.root(.object(registry))
      let heldValues = slots.finalized
      for value in heldValues { _ = heap.root(value) }
      heap.withInternalSlots(of: registry) { $0.finalized = [] }
      for value in heldValues {
        do {
          _ = try callFunction(slots.values[0], this: .undefined, arguments: [value])
        } catch {
          output("Uncaught in a FinalizationRegistry cleanup callback: \(display(error.value))")
        }
      }
    }
    let dead = finalizationRegistries.filter { heap.target(of: $0) == nil }
    for reference in dead { heap.releaseWeakReference(reference) }
    finalizationRegistries.removeAll { dead.contains($0) }
  }
}
