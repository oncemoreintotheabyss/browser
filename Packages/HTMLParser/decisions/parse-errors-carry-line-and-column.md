# Parse errors carry line and column

They are computed only when an error is reported, by walking forward from the previous error's position, so well-formed input pays nothing. html5lib-tests checks them.
