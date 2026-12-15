const url = new URL("https://example.org/?a=1&b=2");
const params = url.searchParams;
console.log(params === url.searchParams, params.get("a"), params.size);

params.append("c", "x y");
console.log(url.href);

params.delete("a");
params.set("b", "é");
console.log(url.search);

params.sort();
console.log(url.search);

url.search = "?z=9";
console.log(params.get("z"), params.size);

url.href = "https://example.org/??q=1";
console.log([...params.keys()].join(","), url.search);

params.delete("?q");
console.log(url.href);

const opaque = new URL("data:space   ?query");
opaque.searchParams.delete("query");
console.log(JSON.stringify(opaque.href));

try {
  url.searchParams = new URLSearchParams();
  console.log("assigned", url.searchParams === params);
} catch (error) {
  console.log(error.constructor.name);
}
