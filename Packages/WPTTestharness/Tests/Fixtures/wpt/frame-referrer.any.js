promise_test(async () => {
  const reported = new Promise((resolve) => addEventListener("message", resolve));
  const frame = document.createElement("iframe");
  frame.src = "/support/referrer-frame.html";
  document.body.appendChild(frame);
  const event = await reported;
  assert_equals(event.data, location.href);
}, "an iframe's document has the referrer its navigation went out with");
