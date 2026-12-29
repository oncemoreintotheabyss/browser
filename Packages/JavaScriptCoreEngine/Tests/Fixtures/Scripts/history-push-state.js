console.log(Object.prototype.toString.call(history), history instanceof History,
  history.length, history.state, history.scrollRestoration);
const state = { step: 1 };
history.pushState(state, "", "c.html?x#y");
console.log(location.href, document.URL, history.length, history.state.step,
  history.state === history.state, history.state === state);
history.replaceState("replaced", "", "/d");
console.log(location.href, history.length, history.state);
history.pushState(null, "");
console.log(location.href, history.length, history.state);
history.scrollRestoration = "manual";
history.scrollRestoration = "sideways";
console.log(history.scrollRestoration);
try { new History(); } catch (error) { console.log(error.name); }
