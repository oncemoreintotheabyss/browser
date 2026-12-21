// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JSParser",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JSParser",
      targets: ["JSParser"]
    )
  ],
  dependencies: [
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../Infra"),
    .package(path: "../JSLexer"),
    .package(path: "../JSRegExp"),
  ],
  targets: [
    .target(
      name: "JSParser",
      dependencies: ["Infra", "JSLexer", "JSRegExp"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JSParserTests",
      dependencies: ["ConformanceRunner", "JSParser"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
