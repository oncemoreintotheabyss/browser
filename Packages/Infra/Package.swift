// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Infra",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Infra",
      targets: ["Infra"]
    )
  ],
  targets: [
    .target(
      name: "Infra",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "InfraTests",
      dependencies: ["Infra"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
