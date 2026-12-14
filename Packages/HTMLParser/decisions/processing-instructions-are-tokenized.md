# Processing instructions are tokenized

The current specification tokenizes `<?target data?>` as a processing instruction token (five new states) instead of a bogus comment, and html5lib-tests expects it.
