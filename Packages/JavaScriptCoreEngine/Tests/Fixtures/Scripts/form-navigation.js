// Each form holds a text entry with a newline and a file named "x.txt".
const makeForm = (attributes) => {
  const form = document.createElement("form");
  for (const [name, value] of Object.entries(attributes)) form.setAttribute(name, value);
  form.addEventListener("formdata", ({ formData }) => {
    formData.append("text", "a b\nc");
    formData.append("upload", new File(["!"], "x.txt"));
  });
  document.body.append(form);
  return form;
};
const frame = document.createElement("iframe");
frame.name = "inner";
document.body.append(frame);

makeForm({ action: "get.html?old#end", target: "inner" }).submit();
makeForm({ action: "post.html?kept", target: "inner", method: "POST" }).submit();
makeForm({ action: "plain.html", target: "inner", method: "post", enctype: "text/plain" }).submit();
makeForm({ action: "parts.html", target: "inner", method: "post", enctype: "multipart/form-data" }).submit();

// The submitter's attributes come before the form's.
const overridden = makeForm({ action: "form.html", target: "nowhere", method: "get" });
const button = document.createElement("button");
for (const [name, value] of [["formaction", "button.html"], ["formmethod", "post"], ["formtarget", "inner"]]) {
  button.setAttribute(name, value);
}
overridden.append(button);
button.click();

// None of these navigates.
makeForm({ action: "dialog.html", target: "inner", method: "dialog" }).submit();
makeForm({ action: "https://[bad", target: "inner" }).submit();
makeForm({ action: "mailto:someone@example.org", target: "inner" }).submit();
const removed = makeForm({ action: "removed.html", target: "inner" });
removed.addEventListener("formdata", () => removed.remove());
removed.submit();

// The later submission of one form replaces the earlier.
const twice = makeForm({ action: "first.html", target: "inner" });
twice.submit();
twice.action = "second.html";
twice.submit();
