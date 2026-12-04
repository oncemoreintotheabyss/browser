function attempt(work) {
  try {
    return work();
  } catch (error) {
    return error;
  } finally {
    work = null;
  }
}
