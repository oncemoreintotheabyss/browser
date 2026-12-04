// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "MIMESniffing",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "MIMESniffing",
      targets: ["MIMESniffing"]
    )
  ],
  targets: [
    .target(
      name: "MIMESniffing",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "MIMESniffingTests",
      dependencies: ["MIMESniffing"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
