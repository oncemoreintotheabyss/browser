// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Style",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .executable(
      name: "print-styles",
      targets: ["print-styles"]
    ),
    .library(
      name: "Style",
      targets: ["Style"]
    ),
  ],
  dependencies: [
    .package(path: "../CSSParser"),
    .package(path: "../DOM"),
    // For the command-line tool and the tests: documents are read from
    // HTML. The library takes a DOMTree and does not depend on it.
    .package(path: "../DocumentParser"),
    .package(path: "../Selectors"),
    .package(path: "../StyleOutput"),
  ],
  targets: [
    .target(
      name: "Style",
      dependencies: ["CSSParser", "DOM", "Selectors", "StyleOutput"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .target(
      name: "StyleTool",
      dependencies: ["DOM", "DocumentParser", "Style", "StyleOutput"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .executableTarget(
      name: "print-styles",
      dependencies: ["StyleTool"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "StyleTests",
      dependencies: [
        "CSSParser", "DocumentParser", "DOM", "Selectors", "Style", "StyleOutput", "StyleTool",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
