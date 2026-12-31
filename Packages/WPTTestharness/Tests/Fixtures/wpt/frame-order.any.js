async_test(t => {
  const order = [];
  for (const name of ["frame-first", "frame-second"]) {
    const frame = document.createElement("iframe");
    frame.src = `support/${name}.html`;
    frame.onload = t.step_func(() => {
      order.push(name);
      if (order.length < 2) return;
      assert_array_equals(order, ["frame-first", "frame-second"]);
      t.done();
    });
    document.body.appendChild(frame);
  }
}, "iframes' documents load in the order they were requested, whichever answer comes first");
