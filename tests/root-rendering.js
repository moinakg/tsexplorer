// Feed R's unboxed replies through the real Shiny handlers. A minimal DOM
// records table cells and rejects invalid coordinates on every canvas.
const assert = require("node:assert/strict");
const {execFileSync} = require("node:child_process");
const fs = require("node:fs");
const vm = require("node:vm");

const fixtures = JSON.parse(execFileSync("Rscript", ["-e", `
  source("model.R")
  real <- function(root, id="A") list(id=id, type="real", root=root)
  run <- function(...) model_experiment(factor_model(list(...)), 35)
  cases <- list(single=run(real(1.25)), negative=run(real(-1.25)),
    opposite=run(real(1.25),real(-1.25,"B")), repeated=run(real(1.25),real(1.25,"B")),
    mixed=run(real(-1.25,"B"),pair_factor(1.25,60)),
    initial=run(pair_factor(1.05,30)), adjusted=run(pair_factor(1.05,72)),
    pair=run(pair_factor(1.25,60)), boundary=run(real(-1)), inside=run(real(.9)))
  cat(jsonlite::toJSON(cases, auto_unbox=TRUE, digits=NA, null="null"))
`], {maxBuffer:4e6}));

const nodes = new Map(), handlers = {}, sent = [];
const arcs = [], markers = [];
function finite(...args) { assert.ok(args.every(Number.isFinite), "Nonfinite coordinates: " + args); }
function context(id) {
  let points;
  return {
    scale:finite, rotate:finite, translate:finite, rect:finite, fillRect:finite, moveTo:finite,
    lineTo(x,y) {finite(x,y); points.push([x,y]);},
    beginPath() {points=[];},
    arc(...args) {finite(...args); if (id === "plane") arcs.push(args);},
    fillText(label,x,y) {finite(x,y);},
    stroke() {if (id === "spec" && this.strokeStyle === "#bf651b") markers.push(points);},
    save(){}, restore(){}, setLineDash(){}, clip(){}, fill(){}
  };
}
function tableBody() {
  return {
    rows:[], replaceChildren() {this.rows=[];},
    insertRow() {
      const row = {cells:[], append(cell) {this.cells.push(cell);},
                   insertCell() {const cell={}; this.append(cell); return cell;}};
      this.rows.push(row);
      return row;
    }
  };
}
function el(id) {
  if (!nodes.has(id)) nodes.set(id, {
    hidden:true, style:{}, children:[], options:[{}], value:"", checked:true,
    clientWidth:400, clientHeight:300, getContext:() => context(id),
    getBoundingClientRect:() => ({width:400,height:300,left:0,top:0}),
    querySelector:el, querySelectorAll:() => [], setAttribute(){}, setPointerCapture(){}
  });
  return nodes.get(id);
}
const roots = tableBody(), systems = tableBody(), peaks = tableBody();
el("roots").tBodies = [roots];
nodes.set("systemRows",systems);
el("spectralSummary").tBodies = [systems,peaks];
for (let i=0;i<2;i++) {
  const row = peaks.insertRow();
  for (let j=0;j<3;j++) row.insertCell();
}
el("radius").value=1.25;
el("angle").value=60;
el(".timeChoice input").value=250;
el('[data-role="method"]').value="parzen";
el('[data-role="scale"]').value="db";
const exercise = {dataset:{preset:"markers"}, setAttribute(){}};
const steps = el("steps");
steps.replaceChildren = () => {steps.children=[];};
steps.append = button => steps.children.push(button);
const browser = vm.createContext({
  document:{getElementById:el, querySelector:el, querySelectorAll:q=>q==="[data-preset]" ? [exercise] : [],
            createElement:()=>({setAttribute(){}, dataset:{}})},
  devicePixelRatio:1, ResizeObserver:class {observe(){}}, clearTimeout,
  $:arg => typeof arg === "function" ? arg() : {on:(key,fn)=>handlers[key]=fn},
  Shiny:{addCustomMessageHandler:(key,fn)=>handlers[key]=fn, setInputValue:(key,data)=>sent.push(data)}
});
for (const file of ["ensemble","ergodicity","model-requests","roots","lab"])
  vm.runInContext(fs.readFileSync("www/"+file+".js","utf8"),browser,{filename:file+".js"});

const cells = row => row.cells.map(c=>c.textContent);
function show(fixture) {
  // A fresh controller request allows the fixture to replace the prior ensemble.
  el("angle").value = +el("angle").value === 60 ? 61 : 60;
  const count = sent.length;
  el("angle").oninput();
  assert.equal(sent.length,count+1);
  arcs.length = markers.length = 0;
  handlers.result({...fixture, revision:sent.at(-1).revision});
  assert.equal(el("upperModel").textContent, "Upper model · AR("+fixture.order+")");
  assert.equal(roots.rows.length,fixture.order);
  assert.equal(arcs.length,fixture.order+1);
  assert.equal(el("spectralSummary").hidden,!fixture.stationary);
  assert.doesNotMatch(roots.rows.map(cells).join()+el("metrics").textContent,/undefined|NaN|Infinity/);
}
assert.equal(fixtures.single.phi,.8);
assert.equal(fixtures.single.positions,"outside");
show(fixtures.single);
assert.deepEqual(cells(roots.rows[0]),["+1.250","—","+0.8000","0.0000"]);
assert.equal(el("eq").textContent,"Xₜ = 0.800 Xₜ₋₁ + aₜ");
assert.equal(cells(systems.rows[0])[2],"No finite period");
show(fixtures.negative);
assert.equal(el("eq").textContent,"Xₜ = − 0.800 Xₜ₋₁ + aₜ");
assert.equal(cells(roots.rows[0])[2],"−0.8000");
show(fixtures.opposite);
assert.equal(el("eq").textContent,"Xₜ = 0.640 Xₜ₋₂ + aₜ");
assert.deepEqual(systems.rows.map(row=>cells(row)[1]),["0.0000","0.5000"]);
assert.equal(markers.length,2);
show(fixtures.repeated);
assert.deepEqual(roots.rows.map(row=>cells(row)[0]),["A · +1.250","B · +1.250"]);
assert.equal(markers.length,1);
show({...fixtures.single, systems:[], peak:null, peakPeriod:null});
assert.equal(markers.length,0);
assert.equal(cells(systems.rows[0])[1],"Unavailable");
assert.deepEqual(cells(peaks.rows[0]).slice(1),["Unavailable","Unavailable"]);
show(fixtures.boundary);
assert.equal(el("status").textContent,"Unit roots");
show(fixtures.inside);
assert.equal(el("status").textContent,"Roots inside the unit circle");
// The pair must also render without any legacy pair-only fields.
for (const key of ["rootReal","rootImag","radius","angle","frequency","systemPeriod","reciprocal"])
  delete fixtures.pair[key];
show(fixtures.pair);
assert.equal(el("eq").textContent,"Xₜ = 0.800 Xₜ₋₁ − 0.640 Xₜ₋₂ + aₜ");
assert.deepEqual(roots.rows.map(row=>cells(row)[1]),["1.25 · +60°","1.25 · −60°"]);
assert.equal(arcs[0][2],75);
for (const sign of [-1,1]) {
  const plane = el("plane"), count = sent.length;
  const event = {button:0,pointerId:1,clientX:200+75*1.25/2,
                 clientY:150+sign*75*1.25*Math.sin(Math.PI/3)};
  plane.onpointerdown(event);
  plane.onpointermove({...event,clientX:200,clientY:150+sign*75});
  assert.equal(sent.length,count);
  plane.onpointerup(event);
  plane.onlostpointercapture(event);
  assert.equal(sent.length,count+1);
  assert.equal(sent.at(-1).factors[0].radius,1);
  assert.equal(sent.at(-1).factors[0].angle_degrees,90);
  show(fixtures.pair);
}
// Only the initial preset sets the angle. A radius step keeps the manual edit.
exercise.onclick();
assert.equal(sent.at(-1).factors[0].angle_degrees,30);
handlers.result({...fixtures.initial,revision:sent.at(-1).revision});
el("angle").value=72;
el("angle").oninput();
handlers.result({...fixtures.adjusted,revision:sent.at(-1).revision});
const beforeStep = sent.length;
steps.children[2].onclick();
assert.equal(sent.length,beforeStep+1);
assert.equal(sent.at(-1).factors[0].radius,1.5);
assert.equal(sent.at(-1).factors[0].angle_degrees,72);

show(fixtures.mixed);
assert.equal(el("reciprocalLabel").textContent,"Real 1/z · Pair |1/z|");
assert.deepEqual(roots.rows.map(row=>cells(row)[2]),["−0.8000","0.8000","0.8000"]);
show(fixtures.single);
assert.equal(el("reciprocalLabel").textContent,"Reciprocal 1/z");
show(fixtures.pair);
assert.equal(el("reciprocalLabel").textContent,"Absolute reciprocal |1/z|");

// Competing controls must edit the committed pair, even when capture loss
// fires synchronously during release.
const plane = el("plane");
let captured;
plane.setPointerCapture = id => { captured = id; };
plane.hasPointerCapture = id => captured === id;
plane.releasePointerCapture = id => {
  assert.equal(captured,id);
  captured = null;
  plane.onlostpointercapture({pointerId:id});
};
const start = {button:0,pointerId:7,clientX:200+75*1.25/2,
               clientY:150-75*1.25*Math.sin(Math.PI/3)};
function preview() {
  plane.onpointerdown(start);
  plane.onpointermove({...start,clientX:200,clientY:75});
  assert.equal(+el("radius").value,1);
  assert.equal(+el("angle").value,90);
}
function checkRestored(count,r,a) {
  plane.onpointermove({...start,clientX:200,clientY:90});
  plane.onpointerup(start);
  plane.onlostpointercapture(start);
  assert.equal(sent.length,count);
  assert.equal(captured,null);
  assert.equal(+el("radius").value,r);
  assert.equal(+el("angle").value,a);
}
for (const [control,r,a] of [["radius",1.05,60],["angle",1.25,30],["closer",1.05,60]]) {
  const count = sent.length;
  preview();
  if (control === "closer") el(control).onclick();
  else {
    el(control).value = control === "radius" ? r : a;
    el(control).oninput();
  }
  assert.equal(sent.length,count+1);
  assert.equal(sent.at(-1).factors[0].angle_degrees,a);
  assert.equal(sent.at(-1).factors[0].radius,r);
  checkRestored(count+1,r,a);
  show(fixtures.pair);
}
for (const event of ["onpointercancel","onlostpointercapture"]) {
  const count = sent.length;
  preview();
  if (event === "onlostpointercapture") captured = null;
  plane[event](start);
  checkRestored(count,1.25,60);
}
// A preset replaces the preview. An accepted reply also ends a new drag
// started while the request was in flight.
const beforePreset = sent.length;
preview();
exercise.onclick();
checkRestored(beforePreset+1,1.05,30);
plane.onpointerdown({...start,clientX:200+75*1.05*Math.cos(Math.PI/6),clientY:150-75*1.05/2});
plane.onpointermove({...start,clientX:200,clientY:75});
assert.equal(captured,start.pointerId);
handlers.result({...fixtures.initial,revision:sent.at(-1).revision});
checkRestored(beforePreset+1,1.05,30);
console.log("Root, spectrum, marker exercise, paused rendering and pointer checks passed");
