// The adapter's testdriver-vendor.js, served in place of upstream's empty one when the
// page's caller gives a driver, as a browser's test runner serves its own: each command goes
// to the adapter as one marked console line, and the adapter settles it by calling back.
(function () {
  const pending = new Map();
  let nextID = 1;

  function send(command, context, fields) {
    if (context !== null && context !== undefined && context !== window) {
      return Promise.reject(new Error(command + "() drives only the page's own window"));
    }
    const id = nextID++;
    return new Promise(function (resolve, reject) {
      pending.set(id, { resolve: resolve, reject: reject });
      const message = Object.assign({ id: id, command: command }, fields);
      console.log("\u0001testdriver " + JSON.stringify(message));
    });
  }

  Object.defineProperty(window, "__testharnessTestDriverAnswer", {
    value: function (id, value, error) {
      const command = pending.get(id);
      pending.delete(id);
      if (error === null) {
        command.resolve(value);
      } else {
        command.reject(new Error(error));
      }
    }
  });

  // Commands the adapter does not do reject at once rather than wait for a person.
  window.test_driver_internal.in_automation = true;
  window.test_driver_internal.delete_all_cookies = function (context) {
    return send("delete_all_cookies", context, {});
  };
  window.test_driver_internal.get_all_cookies = function (context) {
    return send("get_all_cookies", context, {});
  };
  window.test_driver_internal.get_named_cookie = function (name, context) {
    return send("get_named_cookie", context, { name: String(name) });
  };
})();
