// A style element is checked as it is connected and as its text changes after that.
const sheet = document.createElement("style");
sheet.onload = () => console.log("load", sheet.textContent);
sheet.onerror = () => console.log("error", sheet.textContent);
sheet.textContent = ".disconnected-blocked {}";
sheet.textContent = ".one {}";
document.head.append(sheet);
document.body.append(document.createElement("p"));
sheet.textContent = ".blocked-two {}";
sheet.firstChild.data = ".three {}";
sheet.remove();
sheet.firstChild.data = ".blocked-four {}";

const nonced = document.createElement("style");
nonced.nonce = "good";
nonced.textContent = ".blocked-nonced {}";
document.head.append(nonced);
