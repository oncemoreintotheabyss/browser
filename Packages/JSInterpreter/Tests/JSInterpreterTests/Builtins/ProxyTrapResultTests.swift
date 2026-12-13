import JSInterpreter
import Testing

/// What a proxy's trap returns stays alive while the engine runs more user
/// code before it is done with it, under the stress collection policy.
@Suite struct ProxyTrapResultTests {
  /// `churn()` allocates, so a collection runs while a trap does.
  let churn = """
    function churn() { var junk = []; for (var i = 0; i < 1000; i++) junk.push({}); }
    """

  /// for-in walks the prototype a getPrototypeOf trap returns, which only
  /// the walk holds, through traps of its own.
  @Test func aTrapsPrototypeSurvivesTheForInWalk() {
    let source = """
      \(churn)
      function ownKeys(t) { churn(); return Reflect.ownKeys(t); }
      function describe(t, k) { churn(); return Reflect.getOwnPropertyDescriptor(t, k); }
      var churning = { ownKeys: ownKeys, getOwnPropertyDescriptor: describe };
      function makePrototype() { return new Proxy({ b: 2 }, churning); }
      // `has` answers for the prototype's keys, which the target lacks.
      var p = new Proxy({ a: 1 }, { getPrototypeOf: makePrototype, has() { return true; } });
      var keys = [];
      for (var k in p) keys.push(k);
      keys.join()
      """
    #expect(evaluate(source, policy: .stress) == "a,b")
  }

  /// Object.getOwnPropertyDescriptors holds each descriptor's value, and
  /// its result, while the next key's trap runs.
  @Test func descriptorValuesSurviveLaterTraps() {
    let source = """
      \(churn)
      var p = new Proxy({}, {
        ownKeys() { return ['x', 'y']; },
        getOwnPropertyDescriptor(t, k) {
          churn();
          return { value: { name: k }, enumerable: true, configurable: true, writable: true };
        },
      });
      var descriptors = Object.getOwnPropertyDescriptors(p);
      descriptors.x.value.name + descriptors.y.value.name
      """
    #expect(evaluate(source, policy: .stress) == "xy")
  }

  /// The getter read from a trap's descriptor object survives reading its
  /// `set`, which runs user code.
  @Test func aTrapsGetterSurvivesReadingTheSetter() {
    let source = """
      \(churn)
      function makeGetter() { return function () { return 'got'; }; }
      function churnSetter() { churn(); return undefined; }
      var descriptor = {};
      Object.defineProperty(descriptor, 'configurable', { value: true, enumerable: true });
      Object.defineProperty(descriptor, 'get', { get: makeGetter, enumerable: true });
      Object.defineProperty(descriptor, 'set', { get: churnSetter, enumerable: true });
      var p = new Proxy({}, { getOwnPropertyDescriptor() { return descriptor; } });
      Object.getOwnPropertyDescriptor(p, 'x').get()
      """
    #expect(evaluate(source, policy: .stress) == "got")
  }
}
