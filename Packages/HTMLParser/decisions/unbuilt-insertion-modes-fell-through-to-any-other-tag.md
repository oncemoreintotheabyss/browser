# Unbuilt insertion modes fell through to "any other tag"

Tree construction landed over three pull requests.
While it did, a tag whose handling was not written yet was treated as an ordinary element, which always terminates, and the tests that needed it sat on the expected-failure lists.
Rejected: one pull request for all of tree construction (thousands of lines through a merge queue), and an explicit "unimplemented" mode as the tokenizer had (there is no natural place to stop a tree builder).
