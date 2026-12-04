// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "BrowserData",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "BrowserData",
      targets: ["BrowserData"]
    )
  ],
  targets: [
    .target(
      name: "BrowserData",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "BrowserDataTests",
      dependencies: ["BrowserData"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
