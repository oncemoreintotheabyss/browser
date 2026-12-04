// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "StyleOutput",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "StyleOutput",
      targets: ["StyleOutput"]
    )
  ],
  targets: [
    .target(
      name: "StyleOutput",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "StyleOutputTests",
      dependencies: ["StyleOutput"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
