/// Environments: cells the interpreter keeps captured bindings in, so a
/// closure can outlive the call that made its variables.
///
/// An environment is a row of the object arena with no shape: a parent link
/// and numbered slots, the first four inline and the rest in an overflow
/// array. Which binding is in which slot is the compiler's business; the
/// heap only keeps them alive. It is an object cell, but never a language
/// value: no script can name one.
///
/// This is the representation of a Declarative Environment Record whose
/// bindings were placed at compile time (ECMA-262 section 9.1.1.1).
extension JSHeap {
  /// A new environment with `slotCount` slots, each holding `initialValue`.
  /// Pass `JSValue.empty` for bindings that start in their temporal dead
  /// zone.
  public mutating func makeEnvironment(
    parent: JSObject?,
    slotCount: Int,
    initialValue: JSValue = .undefined
  ) -> JSObject {
    let environment = makeObject(kind: .environment, prototype: parent)
    objects[environment.index].extensible = false
    objects[environment.index].slots = InlineArray(repeating: initialValue)
    let overflowCount = slotCount - ObjectRow.inlineSlotCount
    if overflowCount > 0 {
      objects[environment.index].overflow = overflowSlots.insert(
        Array(repeating: initialValue, count: overflowCount))
    }
    return environment
  }

  /// A new environment with the same parent and a copy of the slots:
  /// CopyEnvironment in CreatePerIterationEnvironment, which gives each
  /// iteration of a `for (let ...)` loop its own bindings.
  ///
  /// ECMA-262 section 14.7.4.4: <https://tc39.es/ecma262/#sec-createperiterationenvironment>
  public mutating func copyEnvironment(_ environment: JSObject) -> JSObject {
    var row = objects[environment.index]
    precondition(row.kind == .environment, "Not an environment")
    if row.overflow != SideTable<[JSValue]>.none {
      row.overflow = overflowSlots.insert(overflowSlots[row.overflow])
    }
    noteAllocation()
    return JSObject(index: objects.allocate(row))
  }

  /// The environment this one is inside, or nil for an outermost one.
  public func parent(ofEnvironment environment: JSObject) -> JSObject? {
    objects[environment.index].prototype.object
  }

  public func environmentSlot(_ slot: Int, of environment: JSObject) -> JSValue {
    let row = objects[environment.index]
    if slot < ObjectRow.inlineSlotCount { return row.slots[slot] }
    return overflowSlots[row.overflow][slot - ObjectRow.inlineSlotCount]
  }

  public mutating func setEnvironmentSlot(
    _ slot: Int,
    of environment: JSObject,
    to value: JSValue
  ) {
    writeBarrier(environment, storing: value)
    if slot < ObjectRow.inlineSlotCount {
      objects[environment.index].slots[slot] = value
    } else {
      overflowSlots[objects[environment.index].overflow][slot - ObjectRow.inlineSlotCount] = value
    }
  }
}
