import StyleOutput
import Testing

@testable import Style

/// `inherit` and `initial` copy a property by its entry in `PropertyCopier`,
/// so one without an entry ignores them both.
struct PropertyCopierTests {
  @Test(arguments: StyleProperty.allCases)
  func everyPropertyHasAnEntry(property: StyleProperty) {
    #expect(PropertyCopier.copies(property))
  }
}
