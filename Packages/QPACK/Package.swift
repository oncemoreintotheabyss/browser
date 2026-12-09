// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "QPACK",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "QPACK",
      targets: ["QPACK"]
    )
  ],
  dependencies: [
    .package(path: "../HPACK")
  ],
  targets: [
    .target(
      name: "QPACK",
      dependencies: ["HPACK"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "QPACKTests",
      dependencies: ["HPACK", "QPACK"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
