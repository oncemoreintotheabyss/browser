// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WebIDL",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WebIDL",
      targets: ["WebIDL"]
    )
  ],
  targets: [
    .target(
      name: "WebIDL",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "WebIDLTests",
      dependencies: ["WebIDL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
