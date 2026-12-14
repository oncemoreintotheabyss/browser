# `runScript` is sent in fragments too

A fragment parser normally marks scripts as already started so that they never run, but the streaming variants of the algorithm can run them.
That is a decision about the consumer's document, so the builder reports every `</script>` and the consumer decides.
