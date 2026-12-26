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

const pair = (radius,angle_degrees,id="A") => ({id,type:"complex_pair",radius,angle_degrees});
const real = (root,id="B") => ({id,type:"real",root});
const model = (...factors) => ({factors,innovation_variance:1,n:500});
const opening = model(pair(1.25,60));
const near = model(pair(1.05,60),real(-1.2));
function reply({seed:s, count, revision}, phi = [.8, -.64]) {
  const seeds = Array.from({length:count-1}, (_,i) => s-count+1+i);
  return {revision, phi, seed:s, trace:[s], walk:[-s], level:{z:s},
          earlier:seeds.map(k => [k]), earlierWalk:seeds.map(k => [-k]),
          earlierLevel:seeds.map(k => ({z:k}))};
}

for (const action of ["repeat", "reset", "edit"]) {
  const state = modelRequests();
  let badge;
  function deliver(data) {
    if (state.accept(data)) badge = upperModelLabel(data.phi);
  }
  deliver(reply(state.begin(near)));
  const delayed = reply(state.begin(near,50));
  assert.equal(delayed.seed, 85);
  if (action === "repeat") {
    const selected = state.pairs.get(35);
    const reordered = model({...near.factors[1],color:"red"}, {...near.factors[0],selected:true});
    assert.equal(state.begin(reordered), null);
    assert.equal(state.begin(near), null);
    assert.equal(state.revision, delayed.revision);
    assert.ok(state.pending);
    deliver(delayed);
    assert.deepEqual([...state.pairs.keys()], Array.from({length:51}, (_,i) => 35+i));
    for (const [seed, path] of state.pairs) {
      assert.equal(path.ar[0], seed);
      assert.equal(path.walk[0], -seed);
      assert.equal(path.level.z, seed);
    }
    assert.equal(state.begin(reordered), null);
    assert.equal(state.pairs.get(35), selected);
    assert.deepEqual(reordered.factors.map(f=>f.id), ["B","A"]);
    assert.equal(state.begin(near,1).seed, 86);
  } else {
    const change = action === "reset" ? state.begin(opening,0,true) : state.begin(model(pair(1.05,30),real(-1.2)));
    assert.equal(change.seed, 35);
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
state.accept(reply(state.begin(opening)));
const batch = reply(state.begin(opening,10));
const reset = reply(state.begin(opening,0,true));
assert.equal(state.accept(batch), false);
assert.equal(state.pending, true);
assert.equal(state.accept(reset), true);
assert.deepEqual([...state.pairs.keys()], [35]);

// Coincident factors are distinct editable objects and retain multiplicity.
const coincident = model(real(1.2,"A"),real(1.2,"B"));
const first = state.begin(coincident);
assert.equal(first.factors[0].id, "A");
assert.equal(first.factors[1].id, "B");
state.accept(reply(first));
assert.equal(state.begin(model(real(1.2,"C"),real(1.2,"D"))), null);
for (const changed of [model(real(1.2)), coincident, model(real(-1.2,"A"),real(1.2)),
                       model(real(-1.2,"A"),real(1.2 + Number.EPSILON)),
                       opening, {...opening,innovation_variance:2}]) {
  const edit = state.begin(changed);
  assert.ok(edit);
  state.accept(reply(edit));
  assert.equal(state.pairs.size, 1);
}
state.accept(reply(state.begin({...opening,innovation_variance:2},10)));
assert.equal(state.pairs.size, 11);
state.accept(reply(state.begin({...opening,innovation_variance:2,n:100})));
assert.equal(state.pairs.size, 1);

// A failure may arrive before or after a correction. Neither advances a seed.
const client = modelRequests();
client.accept(reply(client.begin(opening)));
const pinned = client.pairs.get(35);
const failed = client.begin(opening,50);
assert.ok(client.accept({revision:failed.revision, category:"numerical",seed:85,trace:[85]}));
assert.equal(client.pending,false);
assert.equal(client.pairs.size,1);
assert.equal(client.pairs.get(35),pinned);
const retry = client.begin(opening,client.failed.add);
assert.equal(retry.seed,85);
const newer = client.begin(near);
assert.equal(newer.seed,35);
assert.equal(client.accept({revision:retry.revision,category:"validation"}),false);
assert.equal(client.pending,true);
assert.ok(client.accept(reply(newer)));
assert.equal(client.accept({revision:failed.revision,category:"numerical"}),false);
assert.equal(client.failed,null);
const edit = client.begin(opening);
client.accept({revision:edit.revision,category:"validation"});
const sameInput = client.begin(opening);
assert.ok(sameInput);
client.accept({revision:sameInput.revision,category:"validation"});
const correction = client.begin(near);
assert.ok(correction);
client.accept(reply(correction));
const resetAgain = client.begin(near,0,true);
assert.equal(resetAgain.seed,35);
assert.ok(client.accept(reply(resetAgain)));
console.log("Factor identity, badge, delayed batches and retry checks passed");
