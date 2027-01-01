const submit = (action, target, rel) => {
  const form = document.createElement("form");
  Object.assign(form, { action, target, rel });
  document.body.append(form);
  form.submit();
};
submit("blank.html", "_blank", "");
submit("opener.html", "_blank", "opener");
submit("noreferrer.html", "popup", "noreferrer");
submit("top.html", "", "");

const frame = document.createElement("iframe");
document.body.append(frame);
const own = frame.contentDocument.createElement("form");
own.setAttribute("action", "own.html");
own.setAttribute("method", "post");
frame.contentDocument.body.append(own);
own.submit();
console.log(location.href, own.relList.supports("NoOpener"));
