/// Every cell of one agent: its strings, symbols, BigInts, and objects, the
/// atom table, the roots, and the garbage collector that decides when cells
/// die.
///
/// `JSHeap` is noncopyable, and everything that reads or changes it takes it
/// `inout` or borrows it. A copy would duplicate every cell and fork the
/// graph, so the compiler refuses one; and exclusive access is checked at
/// compile time, so a heap confined to one agent costs nothing to keep there.
///
/// Allocation never collects. The collector runs only when the owner asks, at
/// a safepoint: see `collectGarbageIfDue()` and the package's `AGENT.md`.
public struct JSHeap: ~Copyable {
  var strings = CellArena<StringRow>()
  var symbols = CellArena<SymbolRow>()
  let bigInts = BigIntCells()
  var objects = CellArena<ObjectRow>()
  var atoms: [ContiguousArray<UInt16>: UInt32] = [:]
  var shapes = ShapeTree()
  var overflowSlots = SideTable<[JSValue]>()
  var dictionaries = SideTable<PropertyDictionary>()
  var elementStores = SideTable<ElementStore>()
  var callables = SideTable<CallableSlots>()
  var hostData: [UInt32: UInt64] = [:]
  var internalSlots: [UInt32: InternalSlots] = [:]
  var arrayBuffers: [UInt32: ArrayBufferData] = [:]
  var typedArrays: [UInt32: TypedArrayView] = [:]
  var proxies: [UInt32: ProxySlots] = [:]
  var parameterMaps: [UInt32: ParameterMap] = [:]
  /// The key `"length"`, made when the first array is, and kept alive from
  /// then on.
  var lengthKey: PropertyKey?
  /// The shape of a function with only its `length` and `name`, once one is
  /// made with both.
  var functionShape: FunctionPropertiesShape?
  /// The root stack, which is also the interpreter's register file, and so
  /// reachable from inlined code in other modules.
  @usableFromInline var rootStack: [JSValue] = []
  var persistentRoots = SlotTable()
  var weakReferences = SlotTable()
  let policy: CollectionPolicy
  var cellsAllocatedSinceCollection = 0
  var survivorsOfLastCollection = 0
  var collectionCount = 0
  /// Holds nothing. An existential makes the struct address-only, so a
  /// method that reads the heap is handed the heap's address. Without one,
  /// Swift treats the heap as loadable and copies all of it onto the stack
  /// for every non-mutating call made on it through its owner.
  private let addressOnly: any Sendable = ()

  public init(policy: CollectionPolicy = .standard) {
    self.policy = policy
    let reusesRows = !policy.collectsAtEverySafepoint
    strings.reusesRows = reusesRows
    symbols.reusesRows = reusesRows
    bigInts.arena.reusesRows = reusesRows
    objects.reusesRows = reusesRows
  }

  /// Counts a new cell toward the next collection.
  mutating func noteAllocation() {
    cellsAllocatedSinceCollection += 1
  }
}
