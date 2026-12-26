// Compare distances to visible line segments in CSS pixels. Only inspect
// segments whose horizontal range intersects the pointer's search radius.
function nearestPath(paths, x, y, width, height, limit, tolerance = 6) {
  let best = tolerance ** 2, hit = null;
  for (const [seed, values] of paths) {
    const step = width / (values.length - 1);
    const first = Math.max(0, Math.floor((x - tolerance) / step));
    const last = Math.min(values.length - 2, Math.floor((x + tolerance) / step));
    for (let i = first; i <= last; i++) {
      const y0 = height * (1 - values[i] / limit) / 2;
      const y1 = height * (1 - values[i+1] / limit) / 2;
      if (Math.min(y0,y1) > height || Math.max(y0,y1) < 0) continue;
      const dy = y1 - y0, dx = x - i*step;
      const fraction = (dx*step + (y-y0)*dy) / (step*step + dy*dy);
      const u = Math.max(0, Math.min(1, fraction));
      const distance = (dx-u*step)**2 + (y-y0-u*dy)**2;
      if (distance <= best) {
        best = distance;
        hit = seed;
      }
    }
  }
  return hit;
}

function pathPicker(views, surface, selectTime, redraw, onSelection) {
  const el = id => document.getElementById(id);
  const number = el("pathNumber"), solo = el("soloPath"), individual = el("individual");
  const paths = views[0].paths, status = el("selectedSeed");
  let pinned = null, keys = [], preview = null;
  const selected = () => pinned ?? keys[keys.length - 1];

  function paint() {
    for (const view of views) {
      if (!view.track.hidden) paintView(view);
    }
  }

  function paintView({paths, highlight, limit}) {
    const {w,h,line} = surface(highlight);
    if (!individual.checked || !keys.length) return;
    function stroke(seed, color) {
      const values = paths.get(seed);
      const points = values.map((v,i) => [w*i/(values.length-1), h*(1-v/limit)/2]);
      line(points,"rgba(255,255,255,.8)",3.5);
      line(points,color,1.8);
    }
    stroke(selected(), "#253786");
    if (preview != null && preview !== selected()) stroke(preview, "#9c3e08");
  }

  function refresh() {
    keys = Array.from(paths.keys());
    if (!paths.has(pinned) || keys.length < 2) pinned = null;
    preview = null;
    for (const view of views) view.tip.hidden = true;
    const index = keys.indexOf(selected());
    el("picker").disabled = !keys.length;
    number.max = Math.max(1, keys.length);
    number.value = index < 0 ? "" : index + 1;
    el("pathTotal").textContent = "of " + keys.length;
    el("previousPath").disabled = index <= 0;
    el("nextPath").disabled = index >= keys.length - 1;
    el("randomPath").disabled = keys.length < 2;
    el("followPath").disabled = pinned == null;
    solo.disabled = keys.length < 2 || !individual.checked;
    status.textContent = keys.length ? (pinned == null ? "Following latest" : "Pinned") +
      " · Seed " + selected() : "Simulation paused";
    paint();
    onSelection(selected());
  }

  function pin(seed) {
    pinned = seed;
    if (!individual.checked) {
      individual.checked = true;
      redraw();
    } else refresh();
  }

  number.onchange = () => {
    if (number.value && number.validity.valid) pin(keys[number.valueAsNumber-1]);
    else refresh();
  };
  number.onkeydown = event => {
    if (event.key === "Enter") {
      event.preventDefault();
      number.onchange();
    }
  };
  el("previousPath").onclick = () => pin(keys[keys.indexOf(selected())-1]);
  el("nextPath").onclick = () => pin(keys[keys.indexOf(selected())+1]);
  el("randomPath").onclick = () => {
    const offset = 1 + Math.floor(Math.random() * (keys.length - 1));
    pin(keys[(keys.indexOf(selected()) + offset) % keys.length]);
  };
  el("followPath").onclick = () => pin(null);
  solo.onchange = redraw;

  function pick(event, {paths, track, cursor, limit}) {
    if (!individual.checked || solo.checked || event.target === cursor) return null;
    const box = track.getBoundingClientRect();
    return nearestPath(paths, event.clientX-box.left, event.clientY-box.top,
                       box.width, box.height, limit);
  }

  function hover({tip, track, paths}, seed, event) {
    if (preview !== seed) {
      preview = seed;
      paint();
    }
    tip.hidden = seed == null;
    if (seed == null) return;
    const box = track.getBoundingClientRect();
    const x = event.clientX - box.left;
    const values = paths.get(seed);
    const t = Math.round(x / box.width * (values.length-1));
    tip.textContent = "Path " + (keys.indexOf(seed)+1) + " · Seed " + seed +
      " · X[" + (t+1) + "] = " + values[t].toFixed(2);
    tip.style.left = Math.max(0, Math.min(box.width-tip.offsetWidth, x+10)) + "px";
    tip.style.top = event.clientY-box.top > box.height/2 ? "4px" : "auto";
    tip.style.bottom = tip.style.top === "auto" ? "4px" : "auto";
  }

  for (const view of views) {
    const {track} = view;
    track.onpointermove = event => {
      if (track.hasPointerCapture(event.pointerId)) selectTime(event);
      else if (!event.buttons && event.pointerType !== "touch") hover(view, pick(event, view), event);
    };
    track.onpointerleave = () => hover(view, null);
    track.onpointerdown = event => {
      if (event.button !== 0) return;
      const seed = pick(event, view);
      hover(view, null);
      if (seed != null) pin(seed);
      else {
        track.setPointerCapture(event.pointerId);
        selectTime(event);
      }
    };
  }
  return {refresh, reset() {pinned = null; solo.checked = false;}};
}

// Prefix moments of one path. One observation has a mean but no sample SD.
function runningMoments(values) {
  let mean = 0, sum = 0;
  return values.map((value, i) => {
    const delta = value - mean;
    mean += delta / (i + 1);
    sum += delta * (value - mean);
    const variance = i ? sum / i : null;
    return {mean, variance, sd: i ? Math.sqrt(variance) : null};
  });
}
