function load(src) {
  return new Promise((resolve) => {
    const image = new Image();
    image.onload = () => resolve(image);
    image.onerror = () => resolve(null);
    image.src = src;
  });
}

promise_test(async () => {
  const image = await load("/support/size.txt");
  assert_not_equals(image, null, "loaded");
  assert_equals(image.naturalWidth, 3);
  assert_equals(image.height, 5);
}, "an image the page's decoder decodes loads with its size");

promise_test(async () => {
  assert_equals(await load("/support/plain.js"), null);
}, "an image the page's decoder does not decode fires error");
