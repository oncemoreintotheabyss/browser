import Testing

@testable import Infra

/// `InfraValue.OrderedMap`, Infra's ordered map from strings to values.
struct OrderedMapTests {
  @Test func settingAKeyItHasReplacesTheValueWhereItStands() {
    var map: InfraValue.OrderedMap = ["a": .null, "b": .null]
    map["a"] = .boolean(true)
    map["c"] = .number(1)
    #expect(map.keys == ["a", "b", "c"])
    #expect(map["a"] == .boolean(true))
  }

  @Test func settingNilRemovesTheKey() {
    var map: InfraValue.OrderedMap = ["a": .null, "b": .null]
    map["a"] = nil
    #expect(map.keys == ["b"])
    #expect(map["a"] == nil)
  }

  @Test func keysMatchByCodePointNotByCanonicalEquivalence() {
    var map: InfraValue.OrderedMap = ["\u{E9}": .number(1)]
    map["e\u{301}"] = .number(2)
    #expect(map.count == 2)
    #expect(map["e\u{301}"] == .number(2))
  }
}
