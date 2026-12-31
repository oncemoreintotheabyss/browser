const url = URL.createObjectURL(new Blob(["Blob's data"], { type: "image/png" }));
const revoked = URL.createObjectURL(new Blob(["gone"]));
URL.revokeObjectURL(revoked);

for (const source of [url, `${url}#part`, revoked]) {
  document.createElement("img").src = source;
}

const video = document.createElement("video");
video.src = url;

const link = document.createElement("link");
link.rel = "stylesheet";
link.href = url;
document.body.append(link);
