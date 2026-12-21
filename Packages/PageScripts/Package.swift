// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "PageScripts",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "PageScripts",
      targets: ["PageScripts"]
    )
  ],
  dependencies: [
    .package(path: "../DOM"),
    .package(path: "../DocumentParser"),
    .package(path: "../Infra"),
    .package(path: "../ScriptEngineInterface"),
  ],
  targets: [
    .target(
      name: "PageScripts",
      dependencies: ["DOM", "DocumentParser", "Infra", "ScriptEngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "PageScriptsTests",
      dependencies: ["DOM", "DocumentParser", "PageScripts", "ScriptEngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
