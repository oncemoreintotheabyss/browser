// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "CSSParser",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "CSSParser",
      targets: ["CSSParser"]
    )
  ],
  dependencies: [
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../Infra"),
    .package(path: "../TextEncoding"),
    // Tests only: counts web-platform-tests' css-syntax files, which do not run yet.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "CSSParser",
      dependencies: ["Infra", "TextEncoding"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "CSSParserTests",
      dependencies: ["CSSParser", "ConformanceRunner", "TextEncoding", "WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
