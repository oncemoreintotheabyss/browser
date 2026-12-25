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
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../Infra"),
    .package(path: "../Intl"),
    .package(path: "../JSBytecode"),
    .package(path: "../JSHeap"),
    .package(path: "../JSNumerics"),
    .package(path: "../JSParser"),
    .package(path: "../JSRegExp"),
    // Tests only: counts the subtests of web-platform-tests files not run yet.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "JSInterpreter",
      dependencies: [
        "Infra", "Intl", "JSBytecode", "JSHeap", "JSNumerics", "JSParser", "JSRegExp",
      ],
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
    // Unit tests: `swift test --filter JSInterpreterTests` is the fast loop.
    .testTarget(
      name: "JSInterpreterTests",
      dependencies: ["JSInterpreter"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The conformance ratchets, and what only they depend on.
    .testTarget(
      name: "JSInterpreterConformanceTests",
      dependencies: ["ConformanceRunner", "JSInterpreter", "WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
