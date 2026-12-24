import Testing
import XMLSyntax

/// The default limits are the decided numbers in `decisions/`.
@Suite struct XMLLimitsTests {
  let limits = XMLLimits()

  @Test func nestingDepth() {
    #expect(limits.nestingDepth == 2048)
  }

  @Test func attributesPerElement() {
    #expect(limits.attributesPerElement == 4096)
  }

  @Test func nameLength() {
    #expect(limits.nameLength == 50_000)
  }

  @Test func contentLength() {
    #expect(limits.contentLength == 100_000_000)
  }

  @Test func entityExpansions() {
    #expect(limits.entityExpansions == 1_000_000)
  }

  @Test func entityNesting() {
    #expect(limits.entityNesting == 40)
  }

  @Test func amplification() {
    #expect(limits.amplificationThreshold == 8_388_608)
    #expect(limits.amplificationRatio == 100)
  }
}
