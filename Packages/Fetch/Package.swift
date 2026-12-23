// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Fetch",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Fetch",
      targets: ["Fetch"]
    ),
    // Test support for other packages: a WPTTestharness page fetcher that reaches the run's
    // wptserve through Fetcher.
    .library(
      name: "WPTPageFetching",
      targets: ["WPTPageFetching"]
    ),
  ],
  dependencies: [
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../Cookies"),
    .package(path: "../HPACK"),
    .package(path: "../Infra"),
    .package(path: "../MIMESniffing"),
    .package(path: "../QPACK"),
    .package(path: "../TextEncoding"),
    .package(path: "../WebSecurity"),
    .package(path: "../WebURL"),
    .package(path: "../Zstandard"),
    // WPTPageFetching and the tests: reading a test page's markup.
    .package(path: "../HTMLParser"),
    // Tests only: what opaque-response blocking asks of a script, and the generated
    // referrer-policy pages' `TestCase` calls.
    .package(path: "../JSParser"),
    // Tests only: counts the subtests of the files not run yet.
    .package(path: "../WPTSubtests"),
    // Tests only: runs the fetch() API's testharness.js files in JavaScriptCore, with this
    // package's header rules behind the Headers class.
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    .package(path: "../FormEncoding"),
    .package(path: "../JavaScriptCoreEngine"),
    // Tests only: decodes the images a test page's img elements fetch.
    .package(path: "../Images"),
    // Tests only: the selectors a test page's querySelector() parses and matches.
    .package(path: "../Selectors"),
    .package(path: "../Style"),
    // WPTPageFetching and the tests: what a page fetches through.
    .package(path: "../ScriptEngineInterface"),
    .package(path: "../WPTTestharness"),
  ],
  targets: [
    .target(
      name: "Fetch",
      dependencies: [
        "Cookies", "HPACK", "Infra", "MIMESniffing", "QPACK", "TextEncoding", "WebSecurity",
        "WebURL", "Zstandard",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .target(
      name: "WPTPageFetching",
      dependencies: [
        "Cookies", "DOM", "Fetch", "HTMLParser", "ScriptEngineInterface", "WebSecurity", "WebURL",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "FetchTests",
      dependencies: [
        "ConformanceRunner", "Cookies", "DocumentParser", "DOM", "Fetch", "FormEncoding", "HPACK",
        "HTMLParser", "Images", "Infra",
        "JavaScriptCoreEngine", "JSParser", "MIMESniffing", "ScriptEngineInterface", "Selectors",
        "Style", "TextEncoding", "WebSecurity", "WebURL", "WPTPageFetching", "WPTSubtests",
        "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
