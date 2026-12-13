import Testing

@testable import JSHeap

/// Proxy exotic objects (10.5): their slots, their [[Call]], revocation, and
/// the ordinary walks that stop at one and hand it to the interpreter.
@Suite struct ProxyTests {
  @Test func aProxyKeepsItsTargetAndHandlerUntilRevoked() {
    var heap = JSHeap()
    let target = heap.rootedObject()
    let handler = heap.rootedObject()
    let proxy = heap.makeProxy(target: target, handler: handler, call: nil)
    let plain = heap.rootedObject()
    let isProxy = heap.isProxy(proxy)
    let plainIsProxy = heap.isProxy(plain)
    #expect(isProxy)
    #expect(!plainIsProxy)
    #expect(heap.proxySlots(of: proxy) == ProxySlots(target: target, handler: handler))
    #expect(heap.proxySlots(of: plain) == nil)
    heap.revokeProxy(proxy)
    #expect(heap.proxySlots(of: proxy) == ProxySlots(target: nil, handler: nil))
  }

  @Test func aProxyOfAFunctionIsCallableThroughItsHostFunction() {
    var heap = JSHeap()
    let target = heap.makeFunction(
      FunctionSlots(code: 0, realm: 0, flags: [.constructor]), prototype: nil)
    let handler = heap.rootedObject()
    let call = HostFunctionSlots(function: 9, realm: 0, isConstructor: true)
    let callable = heap.makeProxy(target: target, handler: handler, call: call)
    let plain = heap.makeProxy(target: handler, handler: handler, call: nil)
    #expect(heap.typeOf(.object(callable)) == .function)
    #expect(heap.typeOf(.object(plain)) == .object)
    #expect(heap.callableSlots(of: .object(callable)) == .host(call))
    let isConstructor = heap.isConstructor(.object(callable))
    #expect(isConstructor)
    heap.revokeProxy(callable)
    #expect(heap.typeOf(.object(callable)) == .function)
  }

  @Test func walksStopAtAProxyOnTheChain() throws {
    var heap = JSHeap()
    let target = heap.rootedObject()
    let handler = heap.rootedObject()
    let proxy = heap.makeProxy(target: target, handler: handler, call: nil)
    _ = heap.root(.object(proxy))
    let object = heap.rootedObject(prototype: proxy)
    let key = heap.propertyKey("x")
    #expect(heap.get(object, key) == .proxy(proxy))
    #expect(heap.get(proxy, key) == .proxy(proxy))
    #expect(heap.hasProperty(object, key) == .proxy(proxy))
    #expect(try heap.set(object, key, .number(1)) == .proxy(proxy))
    try heap.createDataProperty(object, key, .number(2))
    #expect(heap.get(object, key) == .value(.number(2)))
    #expect(heap.hasProperty(object, key) == .completed(true))
  }

  @Test func setAsksTheInterpreterToDefineOnAProxyReceiver() throws {
    var heap = JSHeap()
    let target = heap.rootedObject()
    let handler = heap.rootedObject()
    let proxy = heap.makeProxy(target: target, handler: handler, call: nil)
    _ = heap.root(.object(proxy))
    let object = heap.rootedObject()
    let key = heap.propertyKey("x")
    #expect(try heap.set(object, key, .number(1), receiver: .object(proxy)) == .defineOnReceiver)
    try heap.createDataProperty(object, key, .number(1))
    #expect(try heap.set(object, key, .number(2), receiver: .object(proxy)) == .defineOnReceiver)
  }

  @Test func theCycleCheckOfSetPrototypeOfStopsAtAProxy() {
    var heap = JSHeap()
    let object = heap.rootedObject()
    let handler = heap.rootedObject()
    let proxy = heap.makeProxy(target: object, handler: handler, call: nil)
    _ = heap.root(.object(proxy))
    let child = heap.rootedObject()
    let viaChild = heap.setPrototypeOf(child, to: proxy)
    let cycleThroughProxy = heap.setPrototypeOf(object, to: child)
    #expect(viaChild)
    #expect(cycleThroughProxy)
  }

  @Test func compatibleDescriptorsFollowValidateAndApply() {
    let heap = JSHeap()
    let frozen = PropertyDescriptor.data(
      .number(1), writable: false, enumerable: true, configurable: false)
    let results = [
      heap.isCompatiblePropertyDescriptor(extensible: true, .data(.number(1)), current: nil),
      heap.isCompatiblePropertyDescriptor(extensible: false, .data(.number(1)), current: nil),
      heap.isCompatiblePropertyDescriptor(
        extensible: true, PropertyDescriptor(value: .number(1)), current: frozen),
      heap.isCompatiblePropertyDescriptor(
        extensible: true, PropertyDescriptor(value: .number(2)), current: frozen),
      heap.isCompatiblePropertyDescriptor(
        extensible: true, PropertyDescriptor(configurable: true), current: frozen),
    ]
    #expect(results == [true, false, true, false, false])
  }

  @Test(arguments: policies)
  func aProxyKeepsItsTargetAndHandlerAlive(_ policy: CollectionPolicy) {
    var heap = JSHeap(policy: policy)
    let target = heap.makeObject(prototype: nil)
    let handler = heap.makeObject(prototype: nil)
    let proxy = heap.makeProxy(target: target, handler: handler, call: nil)
    _ = heap.root(.object(proxy))
    heap.collectGarbage()
    #expect(heap.proxySlots(of: proxy) == ProxySlots(target: target, handler: handler))
    #expect(heap.statistics.objects == 3)
    heap.revokeProxy(proxy)
    heap.collectGarbage()
    #expect(heap.statistics.objects == 1)
  }
}
