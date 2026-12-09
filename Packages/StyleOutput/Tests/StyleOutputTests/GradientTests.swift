import Foundation
import StyleOutput
import Testing

/// Gradients as background images, and their JSON.
@Suite struct GradientTests {
  private func roundTrip(_ image: BackgroundImage) throws -> BackgroundImage {
    try JSONDecoder().decode(BackgroundImage.self, from: JSONEncoder().encode(image))
  }

  @Test func linearGradientSurvivesJSON() throws {
    let gradient = BackgroundImage.gradient(
      .linear(
        LinearGradient(
          direction: .toward(horizontal: .right, vertical: .top),
          stops: [
            ColorStop(color: .currentColor),
            ColorStop(
              color: .absolute(AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1)),
              position: .percentage(percent: 40)),
          ],
          isRepeating: true)))

    #expect(try roundTrip(gradient) == gradient)
  }

  @Test func radialAndConicGradientsSurviveJSON() throws {
    let radial = BackgroundImage.gradient(
      .radial(
        RadialGradient(
          shape: .ellipse,
          size: .radii(horizontal: .length(pixels: 10), vertical: .percentage(percent: 50)),
          position: .topLeft, stops: [ColorStop(color: .transparent)])))
    let conic = BackgroundImage.gradient(
      .conic(
        ConicGradient(
          from: 45, position: .topLeft, stops: [.init(color: .currentColor, turns: 0.5)])))

    #expect(try roundTrip(radial) == radial)
    #expect(try roundTrip(conic) == conic)
  }

  @Test func readsAGradientInAStyle() throws {
    let json = """
      { "background-image": [
        { "linear": { "direction": { "angle": { "degrees": 90 } }, "stops": [], "isRepeating": false } },
        { "url": "a.png" }
      ] }
      """

    let style = try JSONDecoder().decode(ComputedStyle.self, from: Data(json.utf8))

    #expect(
      style.backgroundImage == [
        .gradient(.linear(LinearGradient(direction: .angle(degrees: 90), stops: []))),
        .url(ImageReference(url: "a.png")),
      ])
  }
}
