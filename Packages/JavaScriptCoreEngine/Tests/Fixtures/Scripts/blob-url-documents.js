const blob = new Blob(["Blob's data"], { type: "text/html" });

for (const name of ["script", "iframe"]) {
  const url = URL.createObjectURL(blob);
  const element = document.createElement(name);
  element.src = url;
  document.body.append(element);
  URL.revokeObjectURL(url);
}

const url = URL.createObjectURL(blob);
window.open(url);
frames[0].location = url;
URL.revokeObjectURL(url);

const late = document.createElement("script");
late.src = url;
document.body.append(late);
window.open(url);
