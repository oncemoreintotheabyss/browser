import Testing

@testable import Typesetting

/// The style matching step of the CSS font matching algorithm, on made-up
/// families, so every expectation is exact.
@Suite struct FontFaceMatcherTests {
  static func face(
    _ name: String, weight: Double = 400, stretch: Double = 100, slanted: Bool = false
  ) -> FontFace {
    FontFace(
      postScriptName: name, family: "Family", weight: weight, stretch: stretch, isSlanted: slanted)
  }

  static func bestName(
    among faces: [FontFace],
    weight: Double = 400,
    style: FontStyle = .normal,
    stretch: Double = 100
  ) -> String? {
    let request = FontRequest(
      families: [], weight: weight, style: style, stretch: stretch, size: 16)
    return FontFaceMatcher(request: request).bestFace(among: faces)?.postScriptName
  }

  static let weights: [FontFace] = [
    face("Thin", weight: 100),
    face("Light", weight: 300),
    face("Regular", weight: 400),
    face("Medium", weight: 500),
    face("Bold", weight: 700),
    face("Black", weight: 900),
  ]

  @Test func noFacesMeansNoMatch() {
    #expect(Self.bestName(among: []) == nil)
  }

  @Test(arguments: [
    (100.0, "Thin"), (300, "Light"), (400, "Regular"), (500, "Medium"), (700, "Bold"),
    (900, "Black"),
  ])
  func exactWeightWins(weight: Double, expected: String) {
    #expect(Self.bestName(among: Self.weights, weight: weight) == expected)
  }

  @Test func lightRequestLooksLighterBeforeBolder() {
    #expect(Self.bestName(among: Self.weights, weight: 200) == "Thin")
    #expect(Self.bestName(among: Self.weights, weight: 350) == "Light")
    #expect(Self.bestName(among: [Self.face("Bold", weight: 700)], weight: 200) == "Bold")
  }

  @Test func boldRequestLooksBolderBeforeLighter() {
    #expect(Self.bestName(among: Self.weights, weight: 600) == "Bold")
    #expect(Self.bestName(among: Self.weights, weight: 800) == "Black")
    #expect(Self.bestName(among: Self.weights, weight: 1000) == "Black")
  }

  @Test func normalRequestLooksUpToMediumThenLighterThenBolder() {
    let withoutRegular = Self.weights.filter { $0.weight != 400 }
    #expect(Self.bestName(among: withoutRegular, weight: 400) == "Medium")
    #expect(Self.bestName(among: withoutRegular, weight: 450) == "Medium")

    let withoutMiddle = withoutRegular.filter { $0.weight != 500 }
    #expect(Self.bestName(among: withoutMiddle, weight: 400) == "Light")
    #expect(Self.bestName(among: withoutMiddle, weight: 500) == "Light")
    #expect(Self.bestName(among: [Self.face("Bold", weight: 700)], weight: 400) == "Bold")
  }

  static let styles: [FontFace] = [
    face("Upright"),
    face("Slanted", slanted: true),
    face("BoldUpright", weight: 700),
  ]

  @Test func styleIsChosenBeforeWeight() {
    #expect(Self.bestName(among: Self.styles, style: .italic) == "Slanted")
    #expect(Self.bestName(among: Self.styles, style: .oblique) == "Slanted")
    #expect(Self.bestName(among: Self.styles, weight: 700, style: .italic) == "Slanted")
    #expect(Self.bestName(among: Self.styles, weight: 700) == "BoldUpright")
  }

  @Test func missingStyleFallsBackToTheOther() {
    #expect(Self.bestName(among: [Self.face("Upright")], style: .italic) == "Upright")
    #expect(Self.bestName(among: [Self.face("Slanted", slanted: true)]) == "Slanted")
  }

  static let stretches: [FontFace] = [
    face("Condensed", stretch: 75),
    face("Normal", stretch: 100),
    face("Expanded", stretch: 125),
    face("CondensedBold", weight: 700, stretch: 75),
  ]

  @Test func stretchIsChosenBeforeWeight() {
    #expect(Self.bestName(among: Self.stretches, weight: 700) == "Normal")
    #expect(Self.bestName(among: Self.stretches, weight: 700, stretch: 75) == "CondensedBold")
  }

  @Test func narrowRequestLooksNarrowerBeforeWider() {
    #expect(Self.bestName(among: Self.stretches, stretch: 90) == "Condensed")
    #expect(Self.bestName(among: Self.stretches, stretch: 50) == "Condensed")
    #expect(Self.bestName(among: [Self.face("Expanded", stretch: 125)], stretch: 90) == "Expanded")
  }

  @Test func wideRequestLooksWiderBeforeNarrower() {
    #expect(Self.bestName(among: Self.stretches, stretch: 110) == "Expanded")
    #expect(Self.bestName(among: Self.stretches, stretch: 200) == "Expanded")
  }

  @Test func earliestFaceWinsATie() {
    let twins = [Self.face("First"), Self.face("Second")]
    #expect(Self.bestName(among: twins) == "First")
  }
}
