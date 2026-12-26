// Deterministic delayed Shiny replies, using the page's actual request state.
const assert = require("node:assert/strict");
const vm = require("node:vm");
const fs = require("node:fs");
const {modelRequests, upperModelLabel} = vm.runInNewContext(
  fs.readFileSync("www/model-requests.js", "utf8") + "\n({modelRequests, upperModelLabel})"
);
for (const [index, phi] of [.8, [.8,-.64], [.4,0,-.2], [.5,0,0,-.1]].entries()) {
  assert.equal(upperModelLabel(phi), "Upper model · AR(" + (index+1) + ")");
}

function reply({s, count, revision, r, a}, phi = [.8, -.64]) {
  const seeds = Array.from({length:count-1}, (_,i) => s-count+1+i);
  return {revision, radius:r, angle:a, phi, seed:s, trace:[s], walk:[-s], level:{z:s},
          earlier:seeds.map(k => [k]), earlierWalk:seeds.map(k => [-k]),
          earlierLevel:seeds.map(k => ({z:k}))};
}

for (const action of ["repeat", "reset", "edit"]) {
  const state = modelRequests();
  let badge;
  function deliver(data) {
    if (state.accept(data)) badge = upperModelLabel(data.phi);
  }
  deliver(reply(state.begin(1.05,60)));
  const delayed = reply(state.begin(1.05,60,50));
  assert.equal(delayed.seed, 85);
  if (action === "repeat") {
    assert.equal(state.begin(1.05,60), null);
    assert.equal(state.revision, delayed.revision);
    assert.ok(state.pending);
    deliver(delayed);
    assert.deepEqual([...state.pairs.keys()], Array.from({length:51}, (_,i) => 35+i));
    for (const [seed, path] of state.pairs) {
      assert.equal(path.ar[0], seed);
      assert.equal(path.walk[0], -seed);
      assert.equal(path.level.z, seed);
    }
    assert.equal(state.begin(1.05,60,1).s, 86);
  } else {
    const change = action === "reset" ? state.begin(1.25,60,0,true) : state.begin(1.05,30);
    assert.equal(change.s, 35);
    deliver(reply(change, [.4,0,-.2]));
    const selected = state.pairs.get(35);
    deliver(delayed);
    assert.equal(state.pairs.get(35), selected);
    assert.deepEqual([...state.pairs.keys()], [35]);
    assert.equal(badge, "Upper model · AR(3)");
    assert.equal(state.pending, false);
  }
}
// Even when geometry is identical, Reset must supersede a pending addition.
const state = modelRequests();
state.accept(reply(state.begin(1.25,60)));
const batch = reply(state.begin(1.25,60,10));
const reset = reply(state.begin(1.25,60,0,true));
assert.equal(state.accept(batch), false);
assert.equal(state.pending, true);
assert.equal(state.accept(reset), true);
assert.deepEqual([...state.pairs.keys()], [35]);
console.log("Model badge and delayed batch checks passed");
