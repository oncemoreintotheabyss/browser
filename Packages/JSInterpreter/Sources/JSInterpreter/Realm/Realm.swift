import JSHeap

/// A realm: its intrinsics, its global object, and the global declarative
/// record. The intrinsics are persistent roots, so they live as long as the
/// runtime.
///
/// ECMA-262 section 9.3: <https://tc39.es/ecma262/#sec-code-realms>
struct Realm {
  var globalObject: JSObject
  var objectPrototype: JSObject
  var functionPrototype: JSObject
  var arrayPrototype: JSObject
  var stringPrototype: JSObject
  var numberPrototype: JSObject
  var booleanPrototype: JSObject
  var symbolPrototype: JSObject
  var arrayIteratorPrototype: JSObject
  /// %IteratorPrototype% and %GeneratorPrototype%.
  var iteratorPrototype: JSObject
  var generatorPrototype: JSObject
  var stringIteratorPrototype: JSObject
  var errorPrototypes: [ErrorKind: JSObject] = [:]
  var aggregateErrorPrototype: JSObject
  /// %Array.prototype.values%, which is also every arguments object's
  /// @@iterator.
  var arrayValues: JSObject
  /// %ThrowTypeError%.
  var throwTypeError: JSObject
  /// The global declarative record's bindings, as properties of an object
  /// no script can reach.
  var lexicals: JSObject
  /// The intrinsics the built-ins' installers make, rather than CreateRealm.
  var intrinsics: [Intrinsic: JSObject] = [:]
  /// The object the host made the global `this` (a WindowProxy), if it is
  /// not the global object.
  var hostGlobalThisValue: JSObject?

  /// [[GlobalThisValue]]: the `this` of the realm's scripts and of sloppy
  /// functions called with none.
  var globalThisValue: JSObject {
    hostGlobalThisValue ?? globalObject
  }

  /// An intrinsic an installer made; %Object.prototype% until it has.
  subscript(intrinsic: Intrinsic) -> JSObject {
    intrinsics[intrinsic] ?? objectPrototype
  }
}

/// The intrinsics in `Realm.intrinsics`, alphabetized.
enum Intrinsic: Hashable {
  case arrayBufferConstructor
  case arrayBufferPrototype
  case arrayConstructor
  case arrayIteratorNext
  case asyncFromSyncIteratorPrototype
  case asyncFunctionPrototype
  case asyncGeneratorFunctionPrototype
  case asyncGeneratorPrototype
  case asyncIteratorPrototype
  case asyncDisposableStackPrototype
  case bigIntPrototype
  case dataViewPrototype
  case datePrototype
  case disposableStackPrototype
  /// %eval%, which a call written `eval(...)` compares its callee with.
  case eval
  case finalizationRegistryPrototype
  case functionConstructor
  case generatorFunctionPrototype
  case intlCollatorPrototype
  case intlDateTimeFormatPrototype
  case intlDisplayNamesPrototype
  case intlDurationFormatPrototype
  case intlListFormatPrototype
  case intlLocalePrototype
  case intlNumberFormatPrototype
  case intlPluralRulesPrototype
  case intlRelativeTimeFormatPrototype
  case intlSegmentIteratorPrototype
  case intlSegmenterPrototype
  case intlSegmentsPrototype
  case iteratorHelperPrototype
  case mapIteratorPrototype
  case mapPrototype
  case promiseConstructor
  case promisePrototype
  case regExpConstructor
  case regExpPrototype
  case regExpStringIteratorPrototype
  case setIteratorPrototype
  case setPrototype
  case shadowRealmPrototype
  case sharedArrayBufferConstructor
  case sharedArrayBufferPrototype
  case suppressedErrorPrototype
  case temporalDurationPrototype
  case temporalInstantPrototype
  case temporalPlainDatePrototype
  case temporalPlainDateTimePrototype
  case temporalPlainMonthDayPrototype
  case temporalPlainTimePrototype
  case temporalPlainYearMonthPrototype
  case temporalZonedDateTimePrototype
  case typedArrayConstructor
  case typedArrayConstructorFor(TypedArrayElementType)
  case typedArrayPrototype
  case typedArrayPrototypeFor(TypedArrayElementType)
  case weakMapPrototype
  case weakRefPrototype
  case weakSetPrototype
  case wrapForValidIteratorPrototype
}

extension JSRuntime {
  /// CreateRealm and SetDefaultGlobalBindings, with the few intrinsics the
  /// language needs before the built-in library exists.
  mutating func makeRealm() -> Realm {
    let index = UInt32(realms.count)
    let objectPrototype = heap.makeObject(prototype: nil)
    let functionPrototype = heap.makeHostFunction(
      HostFunctionSlots(
        function: register { _, _ in .undefined }, realm: index, isConstructor: false),
      prototype: objectPrototype)
    let arrayPrototype =
      (try? heap.makeArray(prototype: objectPrototype))
      ?? heap.makeObject(prototype: objectPrototype)
    let iteratorPrototype = heap.makeObject(prototype: objectPrototype)
    let realm = Realm(
      globalObject: heap.makeObject(prototype: objectPrototype), objectPrototype: objectPrototype,
      functionPrototype: functionPrototype, arrayPrototype: arrayPrototype,
      stringPrototype: heap.makeObject(prototype: objectPrototype),
      numberPrototype: heap.makeObject(prototype: objectPrototype),
      booleanPrototype: heap.makeObject(prototype: objectPrototype),
      symbolPrototype: heap.makeObject(prototype: objectPrototype),
      arrayIteratorPrototype: heap.makeObject(prototype: iteratorPrototype),
      iteratorPrototype: iteratorPrototype,
      generatorPrototype: heap.makeObject(prototype: iteratorPrototype),
      stringIteratorPrototype: objectPrototype,
      aggregateErrorPrototype: objectPrototype,
      arrayValues: objectPrototype, throwTypeError: objectPrototype,
      lexicals: heap.makeObject(prototype: nil))
    // Everything else is reachable from these.
    for object in [
      realm.globalObject, objectPrototype, functionPrototype, arrayPrototype, realm.stringPrototype,
      realm.numberPrototype, realm.booleanPrototype, realm.symbolPrototype,
      realm.arrayIteratorPrototype, realm.lexicals, iteratorPrototype, realm.generatorPrototype,
    ] {
      _ = heap.makePersistentRoot(.object(object))
    }
    defineFunctionProperties(functionPrototype, length: 0, name: .string(heap.makeString("")))
    var context = RealmContext(realm: realm, index: index)
    installBuiltins(&context)
    return context.realm
  }

  /// Installs every built-in into the realm being made. Function and
  /// Object come first: the others' functions and prototypes need them.
  private mutating func installBuiltins(_ context: inout RealmContext) {
    installFunctionBuiltins(&context)
    installObjectBuiltins(&context)
    installErrorBuiltins(&context)
    installArrayBuiltins(&context)
    installGlobalBuiltins(&context)
    installURIBuiltins(&context)
    installBooleanBuiltins(&context)
    installNumberBuiltins(&context)
    installStringBuiltins(&context)
    installSymbolBuiltins(&context)
    installBigIntBuiltins(&context)
    installReflectBuiltins(&context)
    installJSONBuiltins(&context)
    installRegExpBuiltins(&context)
    installEscapeBuiltins(&context)
    installMapBuiltins(&context)
    installSetBuiltins(&context)
    installWeakCollections(&context)
    installWeakRefBuiltins(&context)
    installMathBuiltins(&context)
    installDateBuiltins(&context)
    installGeneratorBuiltins(&context)
    installGeneratorFunctionBuiltins(&context)
    installIteratorBuiltins(&context)
    installArrayBufferBuiltins(&context)
    installSharedArrayBufferBuiltins(&context)
    installTypedArrayBuiltins(&context)
    installDataViewBuiltins(&context)
    installAtomicsBuiltins(&context)
    installPromiseBuiltins(&context)
    installAsyncFunctionBuiltins(&context)
    installAsyncGeneratorBuiltins(&context)
    installAsyncFromSyncIteratorPrototype(&context)
    installAsyncGeneratorFunctionBuiltins(&context)
    installProxyBuiltins(&context)
    installDisposableStackBuiltins(&context)
    installAsyncDisposableStackBuiltins(&context)
    installTemporalBuiltins(&context)
    installShadowRealmBuiltins(&context)
    installIntlBuiltins(&context)
  }

  /// Adds a host function to the table and returns its number. `name` is
  /// the [[InitialName]] of the one built-in made with it, if there is one.
  mutating func register(_ function: @escaping HostFunction, name: String = "") -> UInt32 {
    hostFunctions.append(function)
    hostFunctionNames.append(name)
    return UInt32(hostFunctions.count - 1)
  }

  /// A new built-in function object with its `length` and `name`.
  mutating func makeBuiltin(
    _ name: String,
    length: Int,
    realm: UInt32,
    prototype: JSObject,
    isConstructor: Bool = false,
    data: JSValue = .undefined,
    _ body: @escaping HostFunction
  ) -> JSObject {
    let slots = HostFunctionSlots(
      function: register(body, name: name), realm: realm, isConstructor: isConstructor, data: data)
    let function = heap.makeHostFunction(slots, prototype: prototype)
    defineFunctionProperties(function, length: length, name: .string(heap.makeString(name)))
    return function
  }

  /// Defines a property the way built-ins are: writable, configurable, not
  /// enumerable.
  mutating func defineBuiltinProperty(_ object: JSObject, _ key: PropertyKey, _ value: JSValue) {
    _ = try? heap.defineOwnProperty(
      object, key, .data(value, writable: true, enumerable: false, configurable: true))
  }
}
