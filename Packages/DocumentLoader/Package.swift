// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "DocumentLoader",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "DocumentLoader",
      targets: ["DocumentLoader"]
    )
  ],
  dependencies: [
    .package(path: "../DOM"),
    .package(path: "../DocumentParser"),
    .package(path: "../MIMESniffing"),
    .package(path: "../TextEncoding"),
    .package(path: "../WebURL"),
  ],
  targets: [
    .target(
      name: "DocumentLoader",
      dependencies: ["DOM", "DocumentParser", "MIMESniffing", "TextEncoding", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "DocumentLoaderTests",
      dependencies: ["DOM", "DocumentLoader", "DocumentParser", "TextEncoding", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
