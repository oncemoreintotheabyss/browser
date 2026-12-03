// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "EngineInterface",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "EngineInterface",
      targets: ["EngineInterface"]
    )
  ],
  targets: [
    .target(
      name: "EngineInterface",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "EngineInterfaceTests",
      dependencies: ["EngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
