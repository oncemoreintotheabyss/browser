// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JSONBenchmark",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JSONBenchmark",
      targets: ["JSONBenchmark"]
    ),
    .executable(
      name: "json-benchmark",
      targets: ["json-benchmark"]
    ),
  ],
  dependencies: [
    .package(path: "../Infra"),
    .package(path: "../JSHeap"),
    .package(path: "../JSInterpreter"),
    .package(path: "../JSNumerics"),
  ],
  targets: [
    .target(
      name: "JSONBenchmark",
      dependencies: ["Infra", "JSHeap", "JSInterpreter", "JSNumerics"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .executableTarget(
      name: "json-benchmark",
      dependencies: ["JSONBenchmark"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JSONBenchmarkTests",
      dependencies: ["JSONBenchmark"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
