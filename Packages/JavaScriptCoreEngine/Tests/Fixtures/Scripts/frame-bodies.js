const frame = document.createElement("iframe");
document.body.appendChild(frame);
const child = frame.contentWindow;
const methods = Response.prototype;
const typed = (body, type) => new child.Response(body, { headers: { "Content-Type": type } });

(async () => {
  const seen = [];
  seen.push((await methods.bytes.call(new child.Response("a"))) instanceof child.Uint8Array);
  seen.push((await methods.arrayBuffer.call(new child.Response("a"))) instanceof child.ArrayBuffer);
  const blob = await methods.blob.call(typed("a", "text/plain"));
  seen.push(blob instanceof child.Blob, blob.type);
  const form = await methods.formData.call(typed("a=b", "application/x-www-form-urlencoded"));
  seen.push(form instanceof child.FormData, form.get("a"));
  seen.push((await methods.json.call(new child.Response("{}"))) instanceof child.Object);
  seen.push(await methods.text.call(new child.Response("text")));

  const getter = (name) => Object.getOwnPropertyDescriptor(methods, name).get;
  const response = new child.Response("streamed");
  seen.push(getter("body").call(response) instanceof child.ReadableStream);
  seen.push(getter("body").call(response) === response.body);
  seen.push(getter("bodyUsed").call(response));
  seen.push(methods.textStream.call(response) instanceof child.ReadableStream);
  seen.push(getter("bodyUsed").call(response), response.bodyUsed);
  seen.push((await methods.bytes.call(new Response("a"))) instanceof Uint8Array);
  seen.push(await methods.bytes.call({}).catch((reason) => reason instanceof TypeError));
  return seen;
})().then((seen) => console.log(seen.join(" ")), (reason) => console.log(`${reason}`));
