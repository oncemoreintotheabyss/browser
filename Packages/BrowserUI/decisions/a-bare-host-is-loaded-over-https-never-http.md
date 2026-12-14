# A bare host is loaded over HTTPS, never HTTP

`TypedAddress` treats text as already having a scheme only when it contains `://` or starts with `about:` or `data:`, because `localhost:3000` otherwise parses as scheme `localhost`.
