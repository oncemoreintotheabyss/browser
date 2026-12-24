async_test(t => {
  const order = [];
  window.addEventListener("message", t.step_func(event => {
    order.push(event.data);
    if (order.length < 2) return;
    assert_array_equals(order, ["first", "second"]);
    t.done();
  }));
  window.open("support/popup-first.html");
  window.open("support/popup-second.html");
}, "popups' documents load in the order they were opened, whichever answer comes first");
