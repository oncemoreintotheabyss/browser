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
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../DOM"),
    .package(path: "../DocumentParser"),
    .package(path: "../Fetch"),
    .package(path: "../HTMLParser"),
    .package(path: "../Infra"),
    .package(path: "../MIMESniffing"),
    .package(path: "../TextEncoding"),
    .package(path: "../WebURL"),
    // Tests only: names the subtests of the files ported by hand and of the files not run yet.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "DocumentLoader",
      dependencies: [
        "DOM", "DocumentParser", "Fetch", "HTMLParser", "Infra", "MIMESniffing", "TextEncoding",
        "WebURL",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "DocumentLoaderTests",
      dependencies: [
        "ConformanceRunner", "DOM", "DocumentLoader", "DocumentParser", "Fetch", "TextEncoding",
        "WebURL", "WPTSubtests",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
