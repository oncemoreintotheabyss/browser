document.addEventListener("securitypolicyviolation", (event) => console.log(event.sample));
const policy = trustedTypes.createPolicy("allowed", { createHTML: (input) => input });
const fragment = document.createRange().createContextualFragment(
  policy.createHTML("<script>0<\/script><script>1<\/script>"));
fragment.lastChild.append(" + 2");
document.body.append(fragment);
