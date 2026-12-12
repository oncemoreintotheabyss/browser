// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JSHeap",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JSHeap",
      targets: ["JSHeap"]
    )
  ],
  dependencies: [
    .package(path: "../JSNumerics")
  ],
  targets: [
    .target(
      name: "JSHeap",
      dependencies: ["JSNumerics"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .executableTarget(
      name: "JSHeapBenchmark",
      dependencies: ["JSHeap"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JSHeapTests",
      dependencies: ["JSHeap", "JSNumerics"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
