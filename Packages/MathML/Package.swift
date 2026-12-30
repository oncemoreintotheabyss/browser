// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "MathML",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "MathML",
      targets: ["MathML"]
    )
  ],
  dependencies: [
    // Conformance tests only: the ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../StyleOutput"),
  ],
  targets: [
    .target(
      name: "MathML",
      dependencies: ["StyleOutput"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // Unit tests: `swift test --filter MathMLTests` is the fast loop.
    .testTarget(
      name: "MathMLTests",
      dependencies: ["MathML"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The conformance ratchets, and whatever only they depend on.
    .testTarget(
      name: "MathMLConformanceTests",
      dependencies: ["ConformanceRunner", "MathML"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
