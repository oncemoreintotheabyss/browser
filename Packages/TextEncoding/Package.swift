// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "TextEncoding",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "TextEncoding",
      targets: ["TextEncoding"]
    )
  ],
  dependencies: [
    .package(path: "../Infra"),
    // Tests only: the conformance ratchet, and the subtests of the files not run yet.
    .package(path: "../ConformanceRunner"),
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "TextEncoding",
      dependencies: ["Infra"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "TextEncodingTests",
      dependencies: ["ConformanceRunner", "TextEncoding", "WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
