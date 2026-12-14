# The prescan does not skip raw text

(`in-script.html`, `in-style.html`, `in-title.html` stay expected failures), although WebKit and Blink do: html5lib-tests' `encoding/tests1.dat` expects the standard's prescan to find a `meta` in `<script type="text/plain">` and `<style type="text/plain">`, and conformance counts may not go down.
Issue 1075 has the decision.
