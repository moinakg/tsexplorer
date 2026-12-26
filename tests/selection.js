// Run the same hit-testing code used in the browser, without a DOM.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const {nearestPath} = vm.runInNewContext(
  fs.readFileSync("www/ergodicity.js", "utf8") + "\n({nearestPath})"
);
const paths = new Map([[35, [1, -1]], [36, [-1, 1]]]);
const pick = (x, y) => nearestPath(paths, x, y, 200, 100, 1);
assert.equal(pick(40, 20), 35);
assert.equal(pick(40, 80), 36);
assert.equal(pick(100, 50), 36); // later stroke wins exact ties
assert.equal(pick(200, 100), 35);
assert.equal(pick(0, 50), null);
assert.equal(nearestPath(new Map([[1, [2, 2]]]), 50, 0, 100, 100, 1), null);
assert.equal(nearestPath(new Map([[1, [2, -2]]]), 50, 50, 100, 100, 1), 1);
console.log("Path selection checks passed");

const {ensembleLimit, ensembleStats} = vm.runInNewContext(
  fs.readFileSync("www/ensemble.js", "utf8") + "\n({ensembleLimit, ensembleStats})"
);
const samples = new Map([[35, [1, -2]], [36, [-1, 2]]]);
const stats = ensembleStats(Array.from(samples.values()));
assert.equal(ensembleLimit(samples, stats, 1.5, true, false, false), 6);
assert.equal(ensembleLimit(samples, stats, Math.sqrt(500), true, true, true), 4*Math.sqrt(500));
assert.equal(ensembleLimit(samples, stats, 4, false, false, false), 2);
assert.equal(ensembleLimit(samples, stats, 4, false, true, false), 3);
assert.equal(ensembleLimit(samples, stats, 4, false, true, true), 4);
console.log("Comparison scale checks passed");

const {varianceLimits} = vm.runInNewContext(
  fs.readFileSync("www/ensemble.js", "utf8") + "\n({varianceLimits})"
);
const linear = varianceLimits([[2.22, 2.22], [1,500]], false);
assert.equal(linear.low, 0);
assert.equal(linear.high, 500);
const logged = varianceLimits([[0, 0.02, 1], [2, 500]], true);
assert.equal(logged.hasZero, true);
assert.equal(logged.low, -2);
assert.equal(logged.high, 3);
assert.equal(varianceLimits([[0]], true).ticks.length, 0);
console.log("Variance scale checks passed");
