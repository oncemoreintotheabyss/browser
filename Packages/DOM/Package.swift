// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "DOM",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "DOM",
      targets: ["DOM"]
    )
  ],
  targets: [
    .target(
      name: "DOM",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .executableTarget(
      name: "DOMBenchmark",
      dependencies: ["DOM"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "DOMTests",
      dependencies: ["DOM"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
