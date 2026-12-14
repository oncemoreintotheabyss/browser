# `runScript` is the last event of its `</script>` token

The builder reads a token only when its event queue is empty, so a consumer that stops pulling at `runScript` has paused the parser exactly where the specification runs the script.
Nothing else is needed for the seam; what is missing is a way to feed the tokenizer more input.
