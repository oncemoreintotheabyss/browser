// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Cookies",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Cookies",
      targets: ["Cookies"]
    )
  ],
  dependencies: [
    .package(path: "../Infra"),
    .package(path: "../WebURL"),
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    // Tests only: counts the subtests of web-platform-tests' cookie files.
    .package(path: "../WPTSubtests"),
    // Tests only: runs web-platform-tests' cookiestore files in JavaScriptCore, with the
    // window's cookieStore over this package's ScriptCookieStore, WebURL's parser,
    // FormEncoding's URLSearchParams, and TextEncoding's UTF-8.
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    .package(path: "../FormEncoding"),
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../ScriptEngineInterface"),
    .package(path: "../TextEncoding"),
    .package(path: "../WPTTestharness"),
  ],
  targets: [
    .target(
      name: "Cookies",
      dependencies: ["Infra", "WebURL"],
      resources: [
        .process("Resources")
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // What both test targets use: a clock the tests move, a temporary directory, and the kinds
    // of store.
    .target(
      name: "CookiesTestSupport",
      dependencies: ["Cookies"],
      path: "Tests/CookiesTestSupport",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // Unit tests: `swift test --filter CookiesTests` is the fast loop.
    .testTarget(
      name: "CookiesTests",
      dependencies: ["Cookies", "CookiesTestSupport", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The conformance ratchets, and what only they depend on.
    .testTarget(
      name: "CookiesConformanceTests",
      dependencies: [
        "ConformanceRunner", "Cookies", "CookiesTestSupport", "DocumentParser", "DOM",
        "FormEncoding", "JavaScriptCoreEngine", "ScriptEngineInterface", "TextEncoding", "WebURL",
        "WPTSubtests", "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
