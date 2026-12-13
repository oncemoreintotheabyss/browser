// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "ScriptEngineInterface",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "ScriptEngineInterface",
      targets: ["ScriptEngineInterface"]
    )
  ],
  dependencies: [
    .package(path: "../DOM"),
    .package(path: "../DocumentParser"),
  ],
  targets: [
    .target(
      name: "ScriptEngineInterface",
      dependencies: ["DOM", "DocumentParser"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "ScriptEngineInterfaceTests",
      dependencies: ["DOM", "DocumentParser", "ScriptEngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
