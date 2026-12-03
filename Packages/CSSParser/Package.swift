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
  targets: [
    .target(
      name: "CSSParser",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "CSSParserTests",
      dependencies: ["CSSParser"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
