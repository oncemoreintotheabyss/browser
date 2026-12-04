// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JSInterpreter",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JSInterpreter",
      targets: ["JSInterpreter"]
    )
  ],
  dependencies: [
    .package(path: "../JSBytecode"),
    .package(path: "../JSHeap"),
    .package(path: "../JSNumerics"),
    .package(path: "../JSParser"),
    .package(path: "../JSRegExp"),
  ],
  targets: [
    .target(
      name: "JSInterpreter",
      dependencies: ["JSBytecode", "JSHeap", "JSNumerics", "JSParser", "JSRegExp"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .executableTarget(
      name: "JSInterpreterBenchmark",
      dependencies: ["JSHeap", "JSInterpreter"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JSInterpreterTests",
      dependencies: ["JSInterpreter"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
