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
  dependencies: [
    .package(path: "../Infra")
  ],
  targets: [
    .target(
      name: "DOM",
      dependencies: ["Infra"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .executableTarget(
      name: "DOMBenchmark",
      dependencies: ["DOM", "Infra"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "DOMTests",
      dependencies: ["DOM", "Infra"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
