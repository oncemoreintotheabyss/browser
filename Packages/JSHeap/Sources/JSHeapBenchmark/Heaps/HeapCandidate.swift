/// A design for where objects live and who decides when they die.
///
/// Every object in the workload has four properties: a number `weight`, a
/// reference `next`, a reference `other`, and a number `serial`. The `next`
/// links form one cycle through every object in a shuffled order, so following
/// them chases pointers across the whole heap, and `other` points anywhere.
protocol HeapCandidate: ~Copyable {
  static var title: String { get }

  /// Lines of unsafe code (pointer arithmetic, unmanaged references, manual
  /// deallocation) this candidate needed.
  static var unsafeLines: Int { get }

  init()

  /// Allocate every object, set its properties, and keep the first object of
  /// the chain in a root.
  mutating func build(_ workload: HeapWorkload)

  /// Follow `next` from the root `steps` times, summing `weight`.
  func chase(steps: Int) -> Double

  /// Set every object's `other` to `workload.rewireTargets`, in chain order.
  mutating func rewire(_ workload: HeapWorkload)

  /// Make every second object of the chain unreachable: each survivor's
  /// `next` skips one object and its `other` points at itself.
  mutating func dropHalf(objectCount: Int)

  /// Reclaim every unreachable object. Returns how many objects are live.
  mutating func collect() -> Int

  /// Find every reachable object without freeing anything, then clear the
  /// marks. Returns how many it found. This is the marking phase on its own.
  mutating func trace() -> Int

  /// Free everything, including what is still reachable.
  mutating func teardown()
}

/// The graph every heap candidate builds.
struct HeapWorkload {
  let objectCount: Int
  /// `chain[k]` is the serial number of the k-th object along `next`.
  let chain: [Int]
  /// `rewireTargets[k]` is the chain position the k-th object's `other`
  /// points at after rewiring.
  let rewireTargets: [Int]
  /// `initialOthers[k]` is the chain position the k-th object's `other`
  /// points at after building.
  let initialOthers: [Int]

  init(objectCount: Int) {
    precondition(objectCount.isMultiple(of: 2), "dropHalf needs an even object count")
    self.objectCount = objectCount
    var random = SplitMix(state: 7)
    var chain = Array(0..<objectCount)
    for index in stride(from: objectCount - 1, to: 0, by: -1) {
      chain.swapAt(index, random.below(index + 1))
    }
    self.chain = chain
    initialOthers = (0..<objectCount).map { _ in random.below(objectCount) }
    rewireTargets = (0..<objectCount).map { _ in random.below(objectCount) }
  }

  func weight(ofSerial serial: Int) -> Double {
    Double(serial % 97)
  }
}
