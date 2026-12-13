// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JSRegExp",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JSRegExp",
      targets: ["JSRegExp"]
    )
  ],
  dependencies: [
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner")
  ],
  targets: [
    .target(
      name: "JSRegExp",
      resources: [
        .process("Resources")
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JSRegExpTests",
      dependencies: ["ConformanceRunner", "JSRegExp"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
