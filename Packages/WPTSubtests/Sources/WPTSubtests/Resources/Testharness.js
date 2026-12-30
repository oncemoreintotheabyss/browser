// The testharness.js API and a window, standing in for the real ones. Every way of
// registering a subtest adds its name; assertions pass, so a body carries on as it would in a
// browser that passes it. Runs after Harness.js, which it uses.
//
// https://web-platform-tests.org/writing-tests/testharness-api.html
(function (global) {
  "use strict";

  const anything = global.__wptAnything;
  const attempt = global.__wptAttempt;
  const lowerBound = global.__wptLowerBound;
  const names = global.__wptNames;
  const { setTimeout, addEventListener } = global.__wptTimers;

  function name(given, body) {
    if (typeof given === "string") {
      return given;
    }
    return (typeof body === "function" && body.name) || global.document.title || "";
  }

  // A test object: what a subtest's body gets as `t`.
  function testObject() {
    const call = (body, thisArgument, ...args) =>
      typeof body === "function" ? attempt(() => body.apply(thisArgument, args)) : undefined;
    const wrap = (body) => (...args) => call(body, undefined, ...args);
    return anything({
      add_cleanup: () => {},
      done: () => {},
      step: (body, thisArgument, ...args) => call(body, thisArgument, ...args),
      step_func: wrap,
      step_func_done: wrap,
      step_timeout: (body, delay, ...args) => setTimeout(wrap(body), delay, ...args),
      step_wait: () => Promise.resolve(),
      step_wait_func: () => {},
      step_wait_func_done: () => {},
      unreached_func: () => () => {},
    });
  }

  function test(body, given) {
    names.push(name(given, body));
    attempt(body, testObject());
  }

  function async_test(bodyOrName, given) {
    if (typeof bodyOrName !== "function") {
      names.push(name(bodyOrName));
      return testObject();
    }
    names.push(name(given, bodyOrName));
    const object = testObject();
    attempt(bodyOrName, object);
    return object;
  }

  function promise_test(body, given) {
    names.push(name(given, body));
    global.__wptPromiseTests.enqueue(body, testObject());
  }

  function generate_tests(body, cases) {
    for (const [caseName, ...args] of cases) {
      test(() => body(...args), caseName);
    }
  }

  function promise_setup(body) {
    global.__wptPromiseTests.enqueue(body, testObject());
  }

  function fetch(reference) {
    // An IDL test's call with too few arguments, or a null one: no file is missing.
    if (reference === undefined || reference === null) {
      return Promise.reject(new TypeError("Failed to fetch"));
    }
    const text = global.__wptRead(String(reference));
    if (text === undefined || text === null) {
      lowerBound(`fetched ${String(reference)}, which is not in the suite folder`);
      return Promise.reject(new TypeError("Failed to fetch"));
    }
    const response = anything({
      ok: true,
      status: 200,
      json: () => Promise.resolve(JSON.parse(text)),
      text: () => Promise.resolve(text),
    });
    return Promise.resolve(response);
  }

  const harness = {
    add_completion_callback: () => {},
    add_result_callback: () => {},
    add_start_callback: () => {},
    async_test,
    done: () => {},
    fetch_tests_from_shadow_realm: () => lowerBound("ran tests in a shadow realm"),
    fetch_tests_from_window: () => lowerBound("ran tests from another window"),
    fetch_tests_from_worker: () => lowerBound("ran tests in a worker"),
    format_value: (value) => String(value),
    generate_tests,
    promise_rejects_dom: () => Promise.resolve(),
    promise_rejects_exactly: () => Promise.resolve(),
    promise_rejects_js: () => Promise.resolve(),
    promise_setup,
    promise_test,
    setup: (first) => (typeof first === "function" ? attempt(first) : undefined),
    test,
    timeout: () => {},
  };
  Object.assign(global, harness);

  const assertions = [
    "assert_approx_equals", "assert_array_approx_equals", "assert_array_equals",
    "assert_class_string", "assert_equals", "assert_false", "assert_greater_than",
    "assert_greater_than_equal", "assert_implements", "assert_implements_optional",
    "assert_in_array", "assert_less_than", "assert_less_than_equal", "assert_not_equals",
    "assert_object_equals", "assert_own_property", "assert_regexp_match", "assert_true",
    "assert_unreached",
  ];
  for (const assertion of assertions) {
    global[assertion] = () => {};
  }
  for (const assertion of ["assert_throws_dom", "assert_throws_exactly", "assert_throws_js"]) {
    global[assertion] = (...args) => {
      const body = args.find((argument) => typeof argument === "function");
      attempt(() => body && body());
    };
  }

  const location = global.__wptLocation;
  // idlharness.js asks whether it is in a window with `"Window" in self`, which throws no
  // ReferenceError to stand in for, and tests no interface's members when it finds none.
  global.Window = anything();
  global.window = global;
  global.self = global;
  global.location = anything({
    hash: "",
    href: location,
    search: "",
    toString: () => location,
  });
  global.document = anything({ addEventListener, title: "", URL: location });
  global.addEventListener = addEventListener;
  global.removeEventListener = () => {};
  global.setTimeout = setTimeout;
  global.setInterval = setTimeout;
  global.requestAnimationFrame = (handler) => setTimeout(handler, 16);
  global.clearTimeout = () => {};
  global.clearInterval = () => {};
  global.fetch = fetch;
  global.console = anything({ log: () => {} });
  global.GLOBAL = {
    isShadowRealm: () => false,
    isWindow: () => true,
    isWorker: () => false,
  };
})(this);
