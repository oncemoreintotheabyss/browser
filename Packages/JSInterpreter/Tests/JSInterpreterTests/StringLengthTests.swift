import JSInterpreter
import Testing

/// A string longer than the runtime's maximum length is a RangeError, thrown before its code
/// units are gathered, so a script cannot exhaust memory building one (#2901).
@Suite struct StringLengthTests {
  static func name(ofErrorFrom expression: String) -> String {
    var runtime = JSRuntime()
    runtime.maximumStringLength = 100
    return evaluate("try { \(expression); 'no error' } catch (error) { error.name }", in: &runtime)
  }

  @Test func concatenationPastTheMaximumThrows() {
    #expect(Self.name(ofErrorFrom: "'x'.repeat(60) + 'y'.repeat(60)") == "RangeError")
  }

  @Test func concatenationUpToTheMaximumDoesNot() {
    #expect(Self.name(ofErrorFrom: "'x'.repeat(50) + 'y'.repeat(50)") == "no error")
  }

  @Test func aSubstitutionPastTheMaximumThrows() {
    #expect(
      Self.name(ofErrorFrom: "'x'.repeat(10).replace(/(.+)/, '$1'.repeat(20))") == "RangeError")
  }

  @Test func aReplacementPastTheMaximumThrows() {
    #expect(Self.name(ofErrorFrom: "'aa'.replaceAll('a', 'z'.repeat(60))") == "RangeError")
  }

  @Test func aRegExpReplacementPastTheMaximumThrows() {
    #expect(Self.name(ofErrorFrom: "'aa'.replace(/a/g, 'z'.repeat(60))") == "RangeError")
  }

  @Test func repeatAndPadStopAtTheMaximum() {
    #expect(Self.name(ofErrorFrom: "'x'.repeat(101)") == "RangeError")
    #expect(Self.name(ofErrorFrom: "'x'.padEnd(101)") == "RangeError")
  }

  /// test262's `staging/sm/String/replace-math.js`: a replacement 2^36 code units long.
  @Test func aHugeSubstitutionThrowsWithoutBuildingIt() {
    let source = """
      const x = 'x'.repeat(1 << 20);
      const template = '$1'.repeat(1 << 15);
      try { x.replace(/(.+)/g, template); 'no error' } catch (error) { error.name }
      """
    #expect(evaluate(source) == "RangeError")
  }
}
