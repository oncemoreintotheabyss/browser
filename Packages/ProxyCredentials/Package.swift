// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "ProxyCredentials",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "ProxyCredentials",
      targets: ["ProxyCredentials"]
    )
  ],
  dependencies: [
    .package(path: "../Fetch")
  ],
  targets: [
    .target(
      name: "ProxyCredentials",
      dependencies: ["Fetch"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "ProxyCredentialsTests",
      dependencies: ["Fetch", "ProxyCredentials"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
