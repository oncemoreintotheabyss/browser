# Mutation algorithms do the tree surgery and nothing else, for now

The standard's insert, remove, and adopt algorithms also update live ranges and node iterators, queue mutation records, assign slots, enqueue custom element reactions, and run hooks other standards define (insertion steps, removing steps, adopting steps, children changed steps, post-connection steps).
None of those exist yet, so the algorithms here are the validity checks plus the changes to the tree.
The exception is the HTML `template` element's adopting and cloning steps (see "Template contents live in the DOM").
"Host-including inclusive ancestor" follows template contents' hosts; there are no shadow roots yet.

When the Document package needs to react to tree changes (a `<script>` being connected, a `<style>` changing), it reads the change log (see "A change log the owner drains"); `DOMTree` does not call back into other packages.
