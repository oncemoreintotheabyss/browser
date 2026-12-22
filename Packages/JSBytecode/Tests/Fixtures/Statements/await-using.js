async function open(resource) {
  await using handle = resource;
  return handle.read();
}

async function each(resources) {
  for (await using resource of resources) {
    resource.read();
  }
}
