// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Fetch",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Fetch",
      targets: ["Fetch"]
    )
  ],
  dependencies: [
    .package(path: "../Cookies"),
    .package(path: "../MIMESniffing"),
    .package(path: "../WebURL"),
  ],
  targets: [
    .target(
      name: "Fetch",
      dependencies: ["Cookies", "MIMESniffing", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "FetchTests",
      dependencies: ["Cookies", "Fetch", "MIMESniffing", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
