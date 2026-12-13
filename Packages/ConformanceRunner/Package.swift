// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "ConformanceRunner",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "ConformanceRunner",
      targets: ["ConformanceRunner"]
    )
  ],
  targets: [
    .target(
      name: "ConformanceRunner",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "ConformanceRunnerTests",
      dependencies: ["ConformanceRunner"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
