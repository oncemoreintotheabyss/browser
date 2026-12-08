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
    .package(path: "../WebSecurity"),
    .package(path: "../WebURL"),
  ],
  targets: [
    .target(
      name: "Fetch",
      dependencies: ["Cookies", "MIMESniffing", "WebSecurity", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "FetchTests",
      dependencies: ["Cookies", "Fetch", "MIMESniffing", "WebSecurity", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
