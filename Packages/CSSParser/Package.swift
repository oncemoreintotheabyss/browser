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
    .package(path: "../TextEncoding"),
  ],
  targets: [
    .target(
      name: "CSSParser",
      dependencies: ["TextEncoding"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "CSSParserTests",
      dependencies: ["CSSParser", "ConformanceRunner", "TextEncoding"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
