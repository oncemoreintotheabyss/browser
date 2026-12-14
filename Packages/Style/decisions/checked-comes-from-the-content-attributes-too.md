# `:checked` comes from the content attributes too

`DOMSelectorTree` matches `:checked` for an HTML checkbox or radio `input` with `checked`, and an `option` with `selected`: their checkedness and selectedness before any user interaction.
The suite's `:checked` file needs it; the embedder overrides with `states` once there is form state.
