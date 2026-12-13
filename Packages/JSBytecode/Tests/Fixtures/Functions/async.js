async function add(a, b = 1) { const x = await a; return x + b; }
const twice = async (v) => (await v) * 2;
