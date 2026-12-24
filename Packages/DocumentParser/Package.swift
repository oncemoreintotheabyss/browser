// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "DocumentParser",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "DocumentParser",
      targets: ["DocumentParser"]
    )
  ],
  dependencies: [
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../DOM"),
    .package(path: "../HTMLParser"),
    .package(path: "../Infra"),
    .package(path: "../XMLSyntax"),
  ],
  targets: [
    .target(
      name: "DocumentParser",
      dependencies: ["DOM", "HTMLParser", "Infra", "XMLSyntax"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .executableTarget(
      name: "DocumentParserBenchmark",
      dependencies: ["DOM", "DocumentParser", "HTMLParser"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "DocumentParserTests",
      dependencies: [
        "ConformanceRunner", "DOM", "DocumentParser", "HTMLParser", "Infra", "XMLSyntax",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
