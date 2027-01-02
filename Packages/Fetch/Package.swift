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
    // What a page's fetch() classes go through, for whoever connects a script engine to a page.
    .library(
      name: "PageFetching",
      targets: ["PageFetching"]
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
    // Tests only: a test page's document base URLs, from its base elements.
    .package(path: "../HTMLElements"),
    // Tests only: decodes the images a test page's img elements fetch.
    .package(path: "../Images"),
    // Tests only: the selectors a test page's querySelector() parses and matches, from
    // Style's PageStyle.
    .package(path: "../Style"),
    // PageFetching, WPTPageFetching, and the tests: what a page fetches through.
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
      name: "PageFetching",
      dependencies: ["DOM", "Fetch", "ScriptEngineInterface", "WebSecurity", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .target(
      name: "WPTPageFetching",
      dependencies: [
        "Cookies", "DOM", "Fetch", "HTMLParser", "PageFetching", "ScriptEngineInterface",
        "WebSecurity", "WebURL",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // What both test targets use: the fixtures' paths, a fake network serving them and ports
    // of wptserve's handlers, a feed of recorded HTTP/1.1 bytes, and the run's wptserve.
    .target(
      name: "FetchTestSupport",
      dependencies: ["Fetch", "Infra", "WebURL", "WPTPageFetching"],
      path: "Tests/FetchTestSupport",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // Unit tests: `swift test --filter FetchTests` is the fast loop.
    .testTarget(
      name: "FetchTests",
      dependencies: [
        "Cookies", "DOM", "Fetch", "FetchTestSupport", "HPACK", "MIMESniffing", "PageFetching",
        "QPACK", "ScriptEngineInterface", "WebSecurity", "WebURL", "WPTPageFetching",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The conformance ratchets, and what only they depend on.
    .testTarget(
      name: "FetchConformanceTests",
      dependencies: [
        "ConformanceRunner", .product(name: "DocumentCookies", package: "Cookies"),
        "DocumentParser", "DOM", "Fetch", "FetchTestSupport", "FormEncoding",
        "HTMLElements", "HTMLParser", "Images", "Infra", "JavaScriptCoreEngine", "JSParser",
        "MIMESniffing", "PageFetching", "ScriptEngineInterface", "TextEncoding", "WebSecurity",
        "WebURL", "WPTPageFetching", "WPTSubtests", "WPTTestharness",
        .product(name: "PageStyle", package: "Style"),
        .product(name: "WPTPagePolicies", package: "WebSecurity"),
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
