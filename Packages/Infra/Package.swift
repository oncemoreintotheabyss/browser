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
  dependencies: [
    // Tests only: Number::toString, which the JSON serializer takes from its caller.
    .package(path: "../JSNumerics")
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
      dependencies: ["Infra", "JSNumerics"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
