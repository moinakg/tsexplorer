// Shiny unboxes single coefficients and positions. Preserve every lag,
// including zero coefficients, and the server's factor display order.
function normalizeRootResult(data) {
  data.phi = [].concat(data.phi);
  data.positions = [].concat(data.positions);
  data.systems = data.factors.map(f => data.systems?.find(system => system.id === f.id) ??
    {id:f.id, reciprocal:1/(f.type === "real" ? f.root : f.radius)});
  return data;
}

function rootPoints(factors) {
  return factors.flatMap(f => {
    if (f.type === "real") return [{id:f.id, x:f.root, y:0}];
    const theta = f.angle_degrees * Math.PI / 180;
    return [1,-1].map(sign => ({
      id:f.id, x:f.radius*Math.cos(theta), y:sign*f.radius*Math.sin(theta),
      angle:sign*f.angle_degrees
    }));
  });
}

// Use the same pixels per unit for drawing and pointer coordinates.
function rootPlane(w,h) {
  const unit = Math.min(w,h)/4;
  return {
    unit, cx:w/2, cy:h/2,
    pixel: (x,y) => [w/2 + unit*x, h/2 - unit*y],
    point: (x,y) => [(x-w/2)/unit, (h/2-y)/unit]
  };
}

// The controller owns the committed collection. Only the pointer preview
// lives here, so a resize or an incoming result cannot commit an edit.
function createRootEditor(el, surface, factors, commit, colors) {
  const plane = el("plane"), radius = el("radius"), angle = el("angle");
  let drag = null;

  function readPair() {
    const pair = factors().find(f => f.type === "complex_pair");
    return [{id:pair?.id ?? "A", type:"complex_pair", radius:+radius.value, angle_degrees:+angle.value}];
  }

  function cancelDrag() {
    if (!drag) return;
    const {pointerId} = drag;
    // Release can trigger lostpointercapture. Disown the preview first.
    drag = null;
    if (plane.hasPointerCapture(pointerId)) plane.releasePointerCapture(pointerId);
    draw();
  }

  function setPair(r, degrees) {
    cancelDrag();
    radius.value = r;
    if (degrees !== undefined) angle.value = degrees;
    return readPair();
  }

  function draw() {
    const current = drag ? drag.preview : factors();
    const {ctx,w,h,line,text} = surface("plane");
    const {unit,cx,cy,pixel} = rootPlane(w,h);
    if (current.length === 1 && current[0].type === "complex_pair") {
      radius.value = current[0].radius;
      angle.value = current[0].angle_degrees;
      el("rval").value = (+radius.value).toFixed(2);
      el("aval").value = angle.value + "°";
    }
    line([[0,cy],[w,cy]]);
    line([[cx,0],[cx,h]]);
    text("Unit circle", 2, 14, "left");
    text("Re",w-10,cy-8);
    text("Im",cx+15,14);
    text("1",cx+unit+6,cy+16);
    text("−1",cx-unit-9,cy+16);
    ctx.beginPath();
    ctx.arc(cx,cy,unit,0,2*Math.PI);
    ctx.strokeStyle = "#758995";
    ctx.stroke();
    for (const {x,y} of rootPoints(current)) {
      const point = pixel(x,y);
      line([[cx,cy],point],colors.theory,1.6);
      ctx.beginPath();
      ctx.arc(...point,7,0,2*Math.PI);
      ctx.fillStyle = Math.hypot(x,y) > 1 + 1e-8 ? colors.theory : colors.marker;
      ctx.fill();
    }
  }

  function pointer(event) {
    const rect = plane.getBoundingClientRect();
    const {unit,point} = rootPlane(rect.width,rect.height);
    const [x,y] = point(event.clientX-rect.left,event.clientY-rect.top);
    return {x,y,unit};
  }

  plane.onpointerdown = event => {
    if (drag || event.button !== 0) return;
    const {x,y,unit} = pointer(event);
    const current = factors();
    const hit = rootPoints(current).find(p => Math.hypot(x-p.x,y-p.y)*unit <= 14);
    if (!hit || current.length !== 1 || current[0].type !== "complex_pair") return;
    drag = {pointerId:event.pointerId, preview:current};
    plane.setPointerCapture(event.pointerId);
  };
  plane.onpointermove = event => {
    if (!drag || drag.pointerId !== event.pointerId) return;
    const {x,y} = pointer(event);
    radius.value = Math.hypot(x,y);
    angle.value = Math.atan2(Math.abs(y),x)*180/Math.PI;
    drag.preview = readPair();
    draw();
  };
  plane.onpointerup = event => {
    if (!drag || drag.pointerId !== event.pointerId) return;
    const next = drag.preview;
    drag = null;
    commit(next);
  };
  plane.onpointercancel = plane.onlostpointercapture = event => {
    if (drag?.pointerId === event.pointerId) cancelDrag();
  };
  for (const input of [radius, angle]) {
    input.oninput = () => {
      const value = input.value;
      cancelDrag();
      input.value = value;
      commit(readPair());
    };
  }
  el("closer").onclick = () => commit(setPair(1.05));
  return {draw, readPair, setPair, cancelDrag};
}

function rootEquation(phi) {
  const terms = [];
  phi.forEach((value,i) => {
    const magnitude = Math.abs(value).toFixed(3);
    if (magnitude === "0.000") return;
    const sign = value < 0 ? "− " : terms.length ? "+ " : "";
    const lag = String(i+1).replace(/\d/g, digit => "₀₁₂₃₄₅₆₇₈₉"[digit]);
    terms.push(sign + magnitude + " Xₜ₋" + lag);
  });
  return "Xₜ = " + (terms.length ? terms.join(" ") + " + " : "") + "aₜ";
}

function renderRootDetails(el, result) {
  const rows = el("roots").tBodies[0];
  rows.replaceChildren();
  const hasReal = result.factors.some(f => f.type === "real");
  const hasPair = result.factors.some(f => f.type === "complex_pair");
  el("reciprocalLabel").textContent = hasReal && hasPair ? "Real 1/z · Pair |1/z|" :
    hasPair ? "Absolute reciprocal |1/z|" : "Reciprocal 1/z";
  const signed = (x,digits) => (x < 0 ? "−" : "+") + Math.abs(x).toFixed(digits);
  const decay = [];
  for (const [index,factor] of result.factors.entries()) {
    const system = result.systems[index];
    const real = factor.type === "real";
    const multiple = result.factors.length > 1;
    const label = multiple ? factor.id + " · " : "";
    decay.push(label + Math.abs(system.reciprocal).toFixed(3));
    for (const p of rootPoints([factor])) {
      const row = rows.insertRow();
      row.insertCell().textContent = label + (real ? signed(p.x,3) :
        p.x.toFixed(3) + (p.y < 0 ? " − " : " + ") + Math.abs(p.y).toFixed(3) + "i");
      row.insertCell().textContent = real ? "—" :
        factor.radius.toFixed(2) + " · " + signed(p.angle,0) + "°";
      row.insertCell().textContent = real ? signed(system.reciprocal,4) : system.reciprocal.toFixed(4);
      row.insertCell().textContent = !Number.isFinite(system.frequency) ? "Unavailable" :
        real ? system.frequency.toFixed(4) : signed(Math.sign(p.angle)*system.frequency,4);
    }
  }
  el("eq").textContent = rootEquation(result.phi);
  el("status").textContent = result.stationary ? "Stationary" :
    result.positions.includes("inside") ? "Roots inside the unit circle" : "Unit roots";
  el("metrics").textContent = result.stationary ?
    "Decay factor " + decay.join(", ") + " per lag" : "Move the roots outside the circle to resume.";
}
