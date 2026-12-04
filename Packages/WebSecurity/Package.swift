// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WebSecurity",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WebSecurity",
      targets: ["WebSecurity"]
    )
  ],
  targets: [
    .target(
      name: "WebSecurity",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "WebSecurityTests",
      dependencies: ["WebSecurity"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
