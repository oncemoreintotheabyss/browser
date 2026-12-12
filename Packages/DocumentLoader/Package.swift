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
    .package(path: "../Fetch"),
    .package(path: "../HTMLParser"),
    .package(path: "../MIMESniffing"),
    .package(path: "../TextEncoding"),
    .package(path: "../WebURL"),
    // Tests only: counts the subtests of the files not run yet.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "DocumentLoader",
      dependencies: [
        "DOM", "DocumentParser", "Fetch", "HTMLParser", "MIMESniffing", "TextEncoding", "WebURL",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "DocumentLoaderTests",
      dependencies: [
        "DOM", "DocumentLoader", "DocumentParser", "Fetch", "TextEncoding", "WebURL", "WPTSubtests",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
