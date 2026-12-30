// Asks which global it runs in as idlharness.js does before it tests an interface's members.
if ("Window" in self) {
  test(() => {}, "a member of an interface exposed in a window");
}

// Calls fetch() as idlharness.js tests an operation called with too few arguments.
promise_test(() => fetch().catch(() => {}), "too few arguments");
promise_test(() => fetch(null).catch(() => {}), "a null argument");
