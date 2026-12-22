function open(resource) {
  using handle = resource;
  return handle.read();
}

function each(resources) {
  for (using resource of resources) {
    if (resource.skip) continue;
    resource.read();
  }
}
