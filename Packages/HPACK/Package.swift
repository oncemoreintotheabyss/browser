// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "HPACK",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "HPACK",
      targets: ["HPACK"]
    )
  ],
  targets: [
    .target(
      name: "HPACK",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "HPACKTests",
      dependencies: ["HPACK"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
