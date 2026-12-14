# Fixtures that must end mid-token live in their own folder and are tokenized without their final newline

Every file in the repo ends with a newline, but a string, URL, or escape cut off by the end of the input cannot be followed by one.
Rejected: fixture files without a final newline, and inline strings in the tests.
