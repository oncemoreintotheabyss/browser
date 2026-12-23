window.popup = open("first.html");
popup.location.href = "second.html";
window.addEventListener("message", (event) => {
  console.log(`${event.data} ${event.source === popup}`);
});
