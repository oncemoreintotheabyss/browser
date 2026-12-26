/// How a receiver reaches the prototype that holds an inherited cached
/// property, one or two links up its chain.
///
/// The validity rule: a receiver of `receiverShape` and `receiverKind` has no
/// own property with the key, since a shape fixes every own named property
/// and the kind fixes the exotic ones (an array's `length`, a typed array's
/// numeric keys). If its [[Prototype]] is `between`, of `betweenShape`, and
/// that object's [[Prototype]] is `holder` (or, with no `between`, the
/// receiver's [[Prototype]] is `holder`), the property is the holder's own,
/// which the entry's shape and slot then check as for any own property.
///
/// Identities are compared from the receiver outwards, so no object the
/// entry names is read unless a live receiver still links to it: an entry
/// needs no tracing and is safe to keep after its objects die.
struct Inheritance: Hashable, Sendable, BitwiseCopyable {
  let receiverShape: UInt32
  let receiverKind: ObjectKind
  /// The receiver's [[Prototype]] when it is not the holder.
  let between: JSObject?
  let betweenShape: UInt32
  let holder: JSObject
}

extension JSHeap {
  /// Where the object's prototype chain keeps `key`, if it is not the
  /// object's own property but a data property of its prototype or of that
  /// prototype's prototype: the entry for an inline cache, which is never
  /// writable. Nil for an own or missing property, an index, an accessor, a
  /// proxy on the way, a typed array's numeric key, and a receiver or a
  /// prototype between in dictionary mode, whose shape cannot vouch that
  /// the key stays absent.
  public func cacheableInheritedProperty(_ object: JSObject, _ key: PropertyKey)
    -> CachedProperty?
  {
    cacheableInherited(object, key, isAccessor: false)
  }

  /// Where the object's prototype chain keeps `key`, if it is an accessor of
  /// the object's prototype or of that prototype's prototype, under the same
  /// conditions as `cacheableInheritedProperty`: an entry for `cachedGetter`,
  /// as for a DOM attribute's getter or `Map.prototype.size`.
  public func cacheableInheritedAccessor(_ object: JSObject, _ key: PropertyKey)
    -> CachedProperty?
  {
    cacheableInherited(object, key, isAccessor: true)
  }

  private func cacheableInherited(_ object: JSObject, _ key: PropertyKey, isAccessor: Bool)
    -> CachedProperty?
  {
    guard key.arrayIndex == nil, let receiverShape = shape(of: object),
      hidesNothing(object, key), let prototype = getPrototypeOf(object)
    else { return nil }
    let receiverKind = objects[object.index].kind
    if let found = cacheableOwnProperty(prototype, key, isAccessor: isAccessor) {
      let inheritance = Inheritance(
        receiverShape: receiverShape, receiverKind: receiverKind,
        between: nil, betweenShape: 0, holder: prototype)
      return inherited(found, inheritance)
    }
    guard let betweenShape = shape(of: prototype), hidesNothing(prototype, key),
      let holder = getPrototypeOf(prototype),
      let found = cacheableOwnProperty(holder, key, isAccessor: isAccessor)
    else { return nil }
    let inheritance = Inheritance(
      receiverShape: receiverShape, receiverKind: receiverKind,
      between: prototype, betweenShape: betweenShape, holder: holder)
    return inherited(found, inheritance)
  }

  /// Whether a [[Get]] of `key` on the object goes on to its prototype.
  private func hidesNothing(_ object: JSObject, _ key: PropertyKey) -> Bool {
    switch objects[object.index].kind {
    case .callableProxy, .environment, .proxy: return false
    default: break
    }
    return typedArrayIndex(object, key) == nil && ownProperty(of: object, key) == nil
  }

  private func inherited(_ found: CachedProperty, _ inheritance: Inheritance) -> CachedProperty {
    CachedProperty(
      shape: found.shape, slot: found.slot, isWritable: false,
      dictionaryKey: found.dictionaryKey, inheritance: inheritance, isAccessor: found.isAccessor)
  }

  /// The prototype holding an inherited cached property, if the receiver
  /// still reaches it as when it was cached.
  func holder(of receiver: JSObject, _ inheritance: Inheritance) -> JSObject? {
    guard objects[receiver.index].shape == inheritance.receiverShape,
      !objects[receiver.index].isDictionaryMode,
      objects[receiver.index].kind == inheritance.receiverKind,
      let prototype = objects[receiver.index].prototype.object
    else { return nil }
    guard let between = inheritance.between else {
      return prototype == inheritance.holder ? prototype : nil
    }
    guard prototype == between, objects[between.index].shape == inheritance.betweenShape,
      !objects[between.index].isDictionaryMode,
      objects[between.index].prototype == .object(inheritance.holder)
    else { return nil }
    return inheritance.holder
  }
}
