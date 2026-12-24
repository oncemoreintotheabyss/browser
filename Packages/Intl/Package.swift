// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Intl",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Intl",
      targets: ["Intl"]
    )
  ],
  targets: [
    .target(
      name: "Intl",
      resources: [
        .process("Resources")
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // Unit tests. test262's intl402 runs in JSInterpreter, which has the engine.
    .testTarget(
      name: "IntlTests",
      dependencies: ["Intl"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
