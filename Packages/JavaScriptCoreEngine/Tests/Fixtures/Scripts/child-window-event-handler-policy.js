const popup = open();
const target = popup.document.createElement("div");
popup.document.body.append(target);
target.setAttribute("onclick", "console.log('blocked ran')");
target.dispatchEvent(new popup.Event("click"));
console.log(target.onclick);
