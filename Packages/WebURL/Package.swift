// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WebURL",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WebURL",
      targets: ["WebURL"]
    )
  ],
  targets: [
    .target(
      name: "WebURL",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "WebURLTests",
      dependencies: ["WebURL"],
      exclude: ["ExpectedFailures"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
