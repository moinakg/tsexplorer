$(function () {
  const el = id => document.getElementById(id);
  const radius = el("radius"), angle = el("angle"), plane = el("plane");
  const sample = "#5062bf", theory = "#007970", marker = "#bf651b";
  const grid = "#d7e1e7";
  let result, dragging = false;

  const maxPaths = 500;
  const addButtons = document.querySelectorAll("[data-add]");
  const requests = modelRequests();
  const model = {factors:[{id:"A", type:"complex_pair"}], innovation_variance:1, n:500};
  let spectralEdit = 0;
  const pathScale = el("pathScale");
  const layers = document.querySelectorAll(".layers input");
  const processChoice = document.querySelector(".processChoice select");
  const pairs = requests.pairs;
  // Keep a stable Map for the picker. Its values reference the active paths.
  const paths = new Map();
  const comparing = () => !el("comparePanel").hidden;
  const walkMode = () => !comparing() && processChoice.value === "walk";
  const levelMode = () => !comparing() && processChoice.value === "level";
  const stationaryTheory = () => levelMode() ? result.levelTheory : result;
  const marginal = (key, t) => walkMode() ? result.walkTheory[key][t] : stationaryTheory()[key];

  function surface(id) {
    const canvas = el(id), w = canvas.clientWidth, h = canvas.clientHeight;
    canvas.width = w * devicePixelRatio;
    canvas.height = h * devicePixelRatio;
    const ctx = canvas.getContext("2d");
    ctx.scale(devicePixelRatio, devicePixelRatio);
    function line(points, color = grid, width = 1, dash = []) {
      ctx.beginPath();
      ctx.setLineDash(dash);
      ctx.strokeStyle = color;
      ctx.lineWidth = width;
      points.forEach(([x,y]) => ctx.lineTo(x,y));
      ctx.stroke();
    }
    function text(s,x,y,align = "center") {
      ctx.fillStyle = "#52687a";
      ctx.font = "12px system-ui";
      ctx.textAlign = align;
      ctx.fillText(s,x,y);
    }
    return {ctx,w,h,line,text};
  }

  function geometry() {
    const {ctx,w,line,text} = surface("plane");
    const m = w/2, u = w/4, r = +radius.value, t = angle.value*Math.PI/180;
    el("rval").value = r.toFixed(2);
    el("aval").value = angle.value + "°";
    line([[0,m],[w,m]]);
    line([[m,0],[m,w]]);
    text("Unit circle", 2, 14, "left");
    text("Re",w-10,m-8);
    text("Im",m+15,14);
    text("1",m+u+6,m+16);
    text("−1",m-u-9,m+16);
    ctx.beginPath();
    ctx.arc(m,m,u,0,2*Math.PI);
    ctx.strokeStyle = "#758995";
    ctx.stroke();
    for (const sign of [-1,1]) {
      const x = m+u*r*Math.cos(t), y = m+sign*u*r*Math.sin(t);
      line([[m,m],[x,y]],theory,1.6);
      ctx.beginPath();
      ctx.arc(x,y,7,0,2*Math.PI);
      ctx.fillStyle = r > 1 ? theory : marker;
      ctx.fill();
    }
  }

  function axes(id, x0, x1, low, high, ticks, ensemble = false) {
    const {ctx,w,h,line,text} = surface(id);
    let left = ensemble ? 54 : 36;
    if (id === "spec") {
      const label = scale.value === "db" ? "Spectral density (dB)" : "Spectral density";
      el(id).setAttribute("aria-label", label + " by frequency in cycles per observation");
      ctx.save();
      ctx.translate(12,(h-18)/2);
      ctx.rotate(-Math.PI/2);
      text(label,0,0);
      ctx.restore();
      left = high >= 1000 ? 68 : 52;
    }
    const X = x => left+(x-x0)*(w-left-16)/(x1-x0);
    const Y = y => 12+(high-y)*(h-42)/(high-low);
    for (const y of [low,(low+high)/2,high]) {
      line([[left,Y(y)],[w-16,Y(y)]]);
      text(ensemble && y ? y.toFixed(2) : y,left-6,Y(y)+4,"right");
    }
    ticks.forEach(x => text(x,X(x),h-8));
    if (ensemble) {
      // Clip the strokes only. Retain full values for Auto and future redraws.
      ctx.beginPath();
      ctx.rect(left, Y(high), w-left-16, Y(low)-Y(high));
      ctx.clip();
    }
    function plot(points, ...style) {
      line(points.map(([x,y]) => [X(x),Y(y)]), ...style);
    }
    plot.band = (mean, sd) => {
      ctx.beginPath();
      mean.forEach((v,i) => ctx.lineTo(X(i+1), Y(v+sd[i])));
      for (let i = mean.length-1; i >= 0; i--) ctx.lineTo(X(i+1), Y(mean[i]-sd[i]));
      ctx.fillStyle = "rgba(222,112,26,.23)";
      ctx.fill();
    };
    return plot;
  }

  function updateControls() {
    const remaining = maxPaths - paths.size;
    for (const button of addButtons) {
      button.disabled = requests.pending || !paths.size || +button.dataset.add > remaining;
    }
    for (const button of choices) button.setAttribute("aria-disabled", requests.pending);
    for (const button of el("steps").children) {
      button.disabled = !paths.size || (button.dataset.addSample && !remaining);
      button.setAttribute("aria-disabled", requests.pending || button.disabled);
    }
    for (const button of lessonButtons) button.disabled = requests.pending || !paths.size;
    for (const button of jumps) button.disabled = !paths.size;
    processChoice.disabled = requests.pending || !paths.size;
    el("clearPaths").disabled = requests.pending || paths.size < 2;
    el("capacity").textContent = remaining === 0
      ? "Limit of " + maxPaths + " reached. Choose Keep latest only to make room."
      : remaining < 50 ? "Room for " + remaining + " more before the limit of " + maxPaths + "." : "";
  }

  const timeChoice = document.querySelector(".timeChoice input");
  const gaussian = document.querySelector(".densityToggle input");
  const track = el("cursorTrack");
  const primary = {id:"paths", paths, track, cursor:el("cursor"), tip:el("pathPreview"), highlight:"highlight"};
  const partner = {id:"walkPaths", paths:new Map(), track:el("walkTrack"), cursor:el("walkCursor"),
                   tip:el("walkPreview"), highlight:"walkHighlight", walk:true};
  let stats;

  function refreshEnsemble() {
    paths.clear();
    primary.walk = walkMode();
    partner.paths.clear();
    for (const [key, pair] of pairs) {
      paths.set(key, primary.walk ? pair.walk : levelMode() ? pair.level.values : pair.ar);
      if (comparing()) partner.paths.set(key, pair.walk);
    }
    partner.stats = comparing() ? ensembleStats(Array.from(partner.paths.values())) : null;
    const rows = Array.from(paths.values());
    primary.stats = stats = ensembleStats(rows);
    primary.hist = partner.hist = null;
    const walk = walkMode();
    el("arAverage").hidden = walk || levelMode();
    el("levelAverage").hidden = el("levelKey").hidden = !levelMode() || !rows.length;
    el("walkAverage").hidden = !walk || !rows.length;
    el("processHint").textContent = !rows.length ? "All processes pause until the AR(2) roots are outside the unit circle." :
      levelMode() ? "Each path gets its own fixed level Z. At every step we add fresh noise to that level. Both the level and the noise have mean zero and SD 1 across simulations." :
      walk ? "Each walk starts at zero and adds one random step at a time. Its mean stays at zero across the population, but its variance grows with time."
           : "Compare the paths at different times. Do they stay centered around zero with roughly the same spread?";
    el("distributionHint").textContent = walk
      ? "Move the cursor from observation 1 to 500. The bell curve spreads out as the walk accumulates random steps. The theoretical variance equals the observation number."
      : "Each path contributes one value at the cursor. The stationary model has the same distribution at every time, but finite samples vary by chance.";
    pathScale.options[0].textContent = walk ? "Theoretical (±4 SD at 500)" : "Theoretical (±4 SD)";
    el("histRange").textContent = walk ? "Value of Xₜ · Fixed range ±4 SD at observation 500" : "Value of Xₜ · Fixed range ±4 theoretical SD";
    if (comparing()) pathScale.options[0].textContent = "Theoretical (±4 SD at 500)";
    if (!rows.length) return;
    for (const view of comparing() ? [primary,partner] : [primary]) {
      const curve = view.walk ? result.walkTheory.gaussian : stationaryTheory().gaussian;
      const sd = view.walk ? result.walkTheory.sd.at(-1) : stationaryTheory().sd;
      view.hist = marginalHistograms(Array.from(view.paths.values()), 4*sd, Math.max(...curve), view.walk ? 80 : 20);
    }
  }

  const meanPanel = el("meanPanel"), timeMode = el("timeMode");
  const tabs = Array.from(el("ensembleTabs").querySelectorAll("button"));
  let selectedSeed, running;

  function compareMoments() {
    if (meanPanel.hidden) return;
    const t = +timeChoice.value - 1;
    const full = timeMode.value === "full";
    const n = full ? running?.length : t + 1;
    const cells = el("comparison").querySelectorAll("td");
    timeMode.disabled = el("meanTrack").hidden = !running;
    el("meanCursor").style.left = 100*t/499 + "%";
    if (!running) {
      el("meanHeading").textContent = "Simulation paused";
      el("timeColumn").textContent = "Selected path";
      el("ensembleColumn").textContent = "Ensemble";
      cells.forEach(cell => cell.textContent = "—");
      el("comparisonNote").textContent = "Move the roots outside the unit circle to resume.";
      return;
    }
    const path = running[n-1], sd = stats.sd?.[t];
    el("meanHeading").textContent = "Realization " + el("pathNumber").value + " · Seed " + selectedSeed;
    el("timeColumn").textContent = "Path · 1–" + n;
    el("ensembleColumn").textContent = "Ensemble · t = " + (t+1);
    if (levelMode()) {
      el("levelAverage").textContent = "This process is stationary. Its mean is zero, its variance is 2 and any two different times have covariance 1 because they share Z. " +
        "On one path, averaging smooths out the noise but keeps Z. The running mean approaches that path’s level, so the process is not mean ergodic. " +
        "Try selecting another path. Across many independent paths, the levels average toward zero. " +
        "At observation " + (t+1) + ", the variance of the running mean across paths is 1 + 1/t = " +
        result.levelTheory.meanVariance[t].toFixed(3) + ". The table’s theory column describes individual observations.";
    }
    if (walkMode()) {
      el("walkAverage").textContent = "At observation " + (t+1) +
        ", the theoretical variance of the running mean is " +
        result.walkTheory.meanVariance[t].toFixed(3) +
        ". A walk carries earlier shocks forward. Its time average does not settle at zero, even though the population mean is zero at every time. Theory in the table describes the walk at the cursor.";
    }
    const values = [path.mean, stats.mean[t], 0,
                    path.variance, sd == null ? null : sd*sd, marginal("variance",t),
                    path.sd, sd, marginal("sd",t), n, paths.size, null];
    cells.forEach((cell,i) => {
      const value = values[i];
      cell.textContent = value == null ? "—" : i >= 9 ? String(value) : value.toFixed(3);
    });
    el("comparisonNote").textContent = (full
      ? "The table uses the whole selected path. The graph still shows its running mean. "
      : "The table uses the selected path through the cursor. ") +
      "Count gives observations for the path and realizations for the ensemble." +
      (n === 1 || paths.size === 1 ? " Sample variance and SD need at least two values." : "");
  }

  function drawMeans() {
    if (meanPanel.hidden) return;
    compareMoments();
    if (!running) {
      const p = surface("means");
      p.text("Stationary view paused",p.w/2,p.h/2);
      return;
    }
    const z = levelMode() ? pairs.get(selectedSeed).level.z : 0;
    if (levelMode()) el("levelKey").textContent = "Selected level Z = " + z.toFixed(3);
    const peak = Math.max(Math.abs(z), ...running.map(v => Math.abs(v.mean)), ...stats.mean.map(Math.abs));
    const limit = Math.max(.01, Math.ceil(peak*100)/100);
    const plot = axes("means",1,500,-limit,limit,[1,100,200,300,400,500],true);
    if (levelMode()) plot([[1,z],[500,z]], "#7944a6", 2, [2,4]);
    plot(stats.mean.map((v,i) => [i+1,v]), "#c34d00", 1.6);
    plot(running.map((v,i) => [i+1,v.mean]), "#7944a6", 2.3);
    plot([[1,0],[500,0]], "#006c66", 1.6, [7,4]);
  }

  function selectPath(key) {
    selectedSeed = key;
    running = paths.has(key) ? runningMoments(paths.get(key)) : null;
    drawMeans();
    readLesson();
  }

  const lessonButtons = document.querySelectorAll("#ensembleLessons [data-lesson]");
  const jumps = document.querySelectorAll("#ensembleLessons [data-time]");
  let lesson;

  function showLesson(key) {
    lesson = key;
    el("lessonCard").hidden = !key;
    for (const button of lessonButtons) {
      const active = button.dataset.lesson === key;
      button.setAttribute("aria-pressed", active);
      const prompt = el("lesson-" + button.dataset.lesson);
      prompt.hidden = !active;
      prompt.querySelector("details").open = false;
    }
  }

  function readLesson() {
    if (!lesson) return;
    const reading = el("lessonReading");
    if (!running) {
      reading.textContent = "Move the roots outside the unit circle to resume.";
      return;
    }
    const t = +timeChoice.value, i = t - 1;
    const parts = ["t = " + t, paths.size + (paths.size === 1 ? " path" : " paths")];
    if (lesson === "growth") {
      parts.push("AR(2) variance (theory) " + result.variance.toFixed(3),
                 "Walk variance (theory) " + result.walkTheory.variance[i]);
    } else {
      parts.push("Ensemble mean " + stats.mean[i].toFixed(3));
      if (lesson === "spread") {
        parts.push(stats.sd ? "Sample SD " + stats.sd[i].toFixed(3) : "Add a path to estimate SD",
                   "Theoretical SD " + result.sd.toFixed(3));
      } else {
        parts.push("Running mean " + running[i].mean.toFixed(3));
        if (lesson === "offset") parts.push("Level Z " + pairs.get(selectedSeed).level.z.toFixed(3));
      }
    }
    reading.textContent = parts.join(" · ");
  }

  for (const button of lessonButtons) button.onclick = () => {
    const key = button.dataset.lesson;
    const compare = key === "growth", spread = key === "spread";
    showLesson(key);
    if (!compare) processChoice.value = key === "offset" ? "level" : "ar";
    pathScale.value = "theoretical";
    timeChoice.value = compare || key === "time" ? 1 : spread ? 250 : 500;
    el("soloPath").checked = false;
    el("individual").checked = true;
    el("average").checked = el("band").checked = spread;
    el("bounds").checked = spread || compare;
    el("zero").checked = !compare;
    if (compare) {
      el("compareScale").value = "independent";
      varianceScale.value = "linear";
      for (const input of varianceLayers) input.checked = true;
    } else if (!spread) timeMode.value = "cumulative";
    setTab(el(compare ? "compareTab" : spread ? "distributionTab" : "meanTab"), true);
  };
  for (const button of jumps) button.onclick = () => {
    timeChoice.value = button.dataset.time;
    moveCursor();
  };
  showLesson(null);

  function setTab(active, fromLesson = false) {
    if (!fromLesson && (active.getAttribute("aria-selected") !== "true" || !paths.size)) showLesson(null);
    for (const tab of tabs) {
      const chosen = active === tab;
      tab.setAttribute("aria-selected", chosen);
      tab.tabIndex = chosen ? 0 : -1;
      el(tab.getAttribute("aria-controls")).hidden = !chosen;
    }
    document.querySelector(".overlay").classList.toggle("comparing", comparing());
    el("arTitle").hidden = el("walkPlot").hidden = el("pairedDiagnostics").hidden = !comparing();
    refreshEnsemble();
    drawPaths();
  }
  for (const tab of tabs) {
    tab.onclick = () => setTab(tab);
    tab.onkeydown = event => {
      if (!["ArrowLeft","ArrowRight","Home","End"].includes(event.key)) return;
      event.preventDefault();
      const offset = event.key === "ArrowRight" ? 1 : -1;
      const next = event.key === "Home" ? tabs[0] : event.key === "End" ? tabs[tabs.length-1] :
        tabs[(tabs.indexOf(tab) + offset + tabs.length) % tabs.length];
      setTab(next);
      next.focus();
    };
  }
  timeMode.onchange = compareMoments;
  const meanTrack = el("meanTrack");
  meanTrack.onpointerdown = event => {
    meanTrack.setPointerCapture(event.pointerId);
    selectTime(event);
  };
  meanTrack.onpointermove = event => {
    if (meanTrack.hasPointerCapture(event.pointerId)) selectTime(event);
  };

  const varianceLayers = Array.from(document.querySelectorAll(".varianceLayers input"));
  const varianceScale = el("varianceScale");
  const varianceTrack = el("varianceTrack");
  const pairedGaussian = el("pairedGaussian");

  function drawPairedDistributions(t) {
    const cells = el("pairedMoments").querySelectorAll("td");
    el("pairedTime").textContent = t + 1;
    el("varianceCursor").style.left = el("cursor").style.left;
    pairedGaussian.disabled = !paths.size;
    for (const view of [primary, partner]) {
      const id = view.walk ? "walkHistogram" : "arHistogram";
      drawHistogram(view, id, t, pairedGaussian.checked, el(id+"Tails"));
    }
    if (!paths.size) {
      cells.forEach(cell => cell.textContent = "—");
      el("pairedHint").textContent = "Move the roots outside the unit circle to resume.";
      return;
    }
    const ar = primary.stats, walk = partner.stats;
    const values = [ar.mean[t], 0, walk.mean[t], result.walkTheory.mean,
                    ar.variance?.[t], result.variance, walk.variance?.[t], result.walkTheory.variance[t],
                    ar.sd?.[t], result.sd, walk.sd?.[t], result.walkTheory.sd[t]];
    cells.forEach((cell,i) => cell.textContent = values[i] == null ? "—" : values[i].toFixed(3));
    el("pairedHint").textContent = "Each histogram has its own fixed value and density scales. " +
      (paths.size <= 30 ? "Short marks show individual values. " : "") +
      "The table includes all " + paths.size + (paths.size === 1 ? " pair." : " pairs.");
  }

  function drawVariance() {
    if (!comparing()) return;
    const {w,h,line,text} = surface("variancePlot");
    const note = el("varianceNote");
    varianceScale.disabled = varianceTrack.hidden = !paths.size;
    const curves = [
      [primary.stats?.variance, sample, false],
      [paths.size ? Array(result.trace.length).fill(result.variance) : null, sample, true],
      [partner.stats?.variance, "#c34d00", false],
      [result?.walkTheory?.variance, "#c34d00", true]
    ];
    const visible = curves.filter(([values], i) => {
      varianceLayers[i].disabled = !values;
      return values && varianceLayers[i].checked;
    });
    note.textContent = paths.size === 1 ? "Add a second pair to estimate sample variance and SD." : "";
    if (!visible.length) {
      text(paths.size ? "Select a variance curve" : "Simulation paused", w/2,h/2);
      return;
    }

    const log = varianceScale.value === "log";
    const limits = varianceLimits(visible.map(([v]) => v), log);
    if (limits.hasZero) note.textContent = "Zero variances are omitted on the logarithmic scale.";
    if (!limits.ticks.length) {
      text("Choose Linear to see zero values",w/2,h/2);
      return;
    }
    const {ticks,low,high} = limits;
    const X = i => 54+i*(w-70)/499;
    const Y = value => 12+(high-(log ? Math.log10(value) : value))*(h-42)/(high-low);
    for (const v of ticks) {
      line([[54,Y(v)],[w-16,Y(v)]]);
      text(v > 0 && v < .001 ? v.toExponential(0) : String(v),48,Y(v)+4,"right");
    }
    for (const t of [1,100,200,300,400,500]) text(t,X(t-1),h-8);
    for (const [values,color,dashed] of visible) {
      let segment = [];
      function flush() {
        if (segment.length) line(segment,color,dashed ? 2.3 : 1.5,dashed ? [7,4] : []);
        segment = [];
      }
      values.forEach((v,i) => {
        if (log && v === 0) flush();
        else segment.push([X(i),Y(v)]);
      });
      flush();
    }
  }
  for (const input of varianceLayers) input.onchange = drawVariance;
  varianceScale.onchange = drawVariance;
  pairedGaussian.onchange = drawDistribution;
  varianceTrack.onpointerdown = event => {
    varianceTrack.setPointerCapture(event.pointerId);
    selectTime(event);
  };
  varianceTrack.onpointermove = event => {
    if (varianceTrack.hasPointerCapture(event.pointerId)) selectTime(event);
  };

  function drawDistribution() {
    const t = +timeChoice.value - 1;
    timeChoice.disabled = gaussian.disabled = track.hidden = !paths.size;
    partner.track.hidden = !comparing() || !paths.size;
    el("timeValue").value = t + 1;
    el("cursor").style.left = 100*t/499 + "%";
    if (comparing()) {
      drawPairedDistributions(t);
      partner.cursor.style.left = el("cursor").style.left;
      el("pathSD").textContent = "";
      for (const [id, sd] of [["arReadout",result?.sd],["walkReadout",result?.walkTheory?.sd[t]]]) {
        el(id).textContent = paths.size ? "Theoretical SD at t = " + (t+1) + " · " + sd.toFixed(3) : "";
      }
      return;
    }
    el("pathSD").textContent = primary.hist ? "Theoretical SD" + (walkMode() ? " at t = " + (t+1) : "") +
      " · " + marginal("sd",t).toFixed(3) : "";
    if (!meanPanel.hidden) return;
    drawHistogram(primary, "histogram", t, gaussian.checked, el("tails"));
    const cells = el("moments").querySelectorAll("td");
    el("sampleNote").textContent = "";
    if (!primary.hist) {
      cells.forEach(cell => cell.textContent = "—");
      return;
    }

    const sd = stats.sd?.[t];
    const moments = [stats.mean[t], 0, sd == null ? null : sd*sd, marginal("variance",t), sd, marginal("sd",t)];
    cells.forEach((cell,i) => cell.textContent = moments[i] == null ? "—" : moments[i].toFixed(3));
    const rug = paths.size <= 30;
    el("sampleNote").textContent = (rug ? "Short marks show individual values. " : "") +
      (paths.size === 1 ? "Sample variance and SD need two or more paths." : "Statistics include all " + paths.size + " values.");
  }

  function drawHistogram({paths,hist,walk}, id, t, showGaussian, warning) {
    const {ctx,w,h,line,text} = surface(id);
    warning.textContent = "";
    if (!hist) {
      text("Simulation paused",w/2,h/2);
      return;
    }
    const {limit,peak,columns} = hist;
    const {density,outside} = columns[t];
    if (outside) warning.textContent = outside + " of " + paths.size + " values outside the histogram range.";

    const left = 48, width = w-left-20, base = h-30;
    const X = fraction => left + fraction*width;
    const Y = value => base - value/peak*(base-24);
    text("Density",left,13,"left");
    for (const y of [0,peak/2,peak]) {
      line([[left,Y(y)],[X(1),Y(y)]]);
      text(y.toFixed(3),left-6,Y(y)+4,"right");
    }
    for (const x of [-1,0,1]) text((limit*x).toFixed(2),X((x+1)/2),h-6);
    ctx.fillStyle = walk ? "#c34d0099" : "#5062bf99";
    density.forEach((v,i) => ctx.fillRect(X(i/density.length),Y(v),width/density.length-0.5,base-Y(v)));
    if (showGaussian) {
      // Map the standard Gaussian supplied by R to the current walk SD.
      const curve = walk ? result.walkTheory.gaussian : stationaryTheory().gaussian;
      const scale = walk ? result.walkTheory.sd[t] : 1;
      const fraction = walk ? scale / result.walkTheory.sd.at(-1) : 1;
      line(curve.map((v,i) => [X(.5 + fraction*(i/(curve.length-1)-.5)),Y(v/scale)]),theory,2.5);
    }
    if (paths.size <= 30) {
      for (const path of paths.values()) {
        if (Math.abs(path[t]) > limit) continue;
        const x = X((path[t]/limit+1)/2);
        line([[x,base],[x,base+8]],"#253786",2);
      }
    }
  }

  function selectTime(event) {
    const box = event.currentTarget.getBoundingClientRect();
    timeChoice.value = 1 + Math.round(499*(event.clientX-box.left)/box.width);
    moveCursor();
  }
  function moveCursor() {
    drawDistribution();
    compareMoments();
    readLesson();
  }
  const picker = pathPicker([primary, partner], surface, selectTime, drawPaths, selectPath);
  timeChoice.oninput = moveCursor;
  gaussian.onchange = drawDistribution;

  function drawPaths() {
    drawDistribution();
    drawVariance();
    const count = paths.size;
    updateControls();
    el("pathCount").textContent = count + (count === 1 ? " realization" : " realizations") +
      (count ? " · Latest seed " + result.seed : "");
    pathScale.disabled = !count;
    for (const input of layers) input.disabled = !count || (input.id === "band" && count < 2);
    el("noLayers").hidden = !count || Array.from(layers).some(input => input.checked && !input.disabled);
    el("bandHint").textContent = count === 1 ? "Add another realization to estimate the ensemble SD." : "";
    el("outside").textContent = "";
    el("compareScale").disabled = !count;
    const views = comparing() ? [primary, partner] : [primary];
    if (!count) {
      for (const view of views) {
        const p = surface(view.id);
        p.text("Move AR(2) roots outside the circle",p.w/2,p.h/2);
      }
      picker.refresh();
      return;
    }

    const fixed = pathScale.value === "theoretical";
    for (const view of views) {
      const sd = view.walk ? result.walkTheory.sd.at(-1) : stationaryTheory().sd;
      view.limit = ensembleLimit(view.paths, view.stats, sd, fixed,
                                 el("band").checked, el("bounds").checked);
    }
    if (comparing() && el("compareScale").value === "shared") {
      primary.limit = partner.limit = Math.max(primary.limit, partner.limit);
    }
    const warnings = [];
    for (const view of views) {
      const outside = drawEnsemble(view);
      if (outside) warnings.push((view.walk ? "Random walk" : levelMode() ? "Random level" : "AR(2)") + " · " + outside +
        (outside === 1 ? " observation outside the visible range." : " observations outside the visible range."));
    }
    if (warnings.length) el("outside").textContent = warnings.join(" ") + " Choose Auto to see all values.";
    picker.refresh();
  }

  function drawEnsemble({id,paths,stats,limit,walk}) {
    const showBand = el("band").checked && stats.sd;
    let outside = 0;
    for (const values of paths.values()) {
      for (const value of values) if (Math.abs(value) > limit) outside++;
    }
    const plot = axes(id, 1, 500, -limit, limit, [1, 100, 200, 300, 400, 500], true);
    if (showBand) plot.band(stats.mean, stats.sd);
    if (el("individual").checked && !el("soloPath").checked) {
      const faded = "rgba(80,98,191," + Math.min(.38, 1 / Math.sqrt(paths.size)) + ")";
      for (const values of paths.values()) {
        plot(values.map((v,i) => [i+1,v]), faded, 1);
      }
    }
    if (el("bounds").checked) {
      for (const sign of [-1,1]) {
        const points = walk ? result.walkTheory.sd.map((sd,i) => [i+1,sign*sd])
          : [[1,sign*stationaryTheory().sd],[500,sign*stationaryTheory().sd]];
        // Dark edges keep the yellow dashes visible over white space too.
        plot(points, "#283546", 5, [9,4]);
        plot(points, "#ffed38", 3, [9,4]);
      }
    }
    if (el("average").checked) plot(stats.mean.map((v,i) => [i+1,v]), "#c34d00", 2.3);
    if (el("zero").checked) plot([[1,0],[500,0]], "#004b40", 2, [12,5]);
    return outside;
  }

  const controls = el("spectralControls");
  const option = role => controls.querySelector('[data-role="' + role + '"]');
  const method = option("method"), scale = option("scale");
  const slider = controls.querySelector('input[type="range"]');
  const defaultMethod = method.value;
  const defaults = {raw:0, daniell:7, parzen:50, bartlett:50};
  const widths = {...defaults};
  let editTimer;

  function spectrumSettings() {
    return {method:method.value, width:widths[method.value]};
  }

  function showBandwidth() {
    const daniell = method.value === "daniell";
    controls.querySelector(".smoothing").hidden = method.value === "raw";
    el("parameter").textContent = daniell ? "Window span (bins)" : "Maximum lag M";
    slider.min = daniell ? 1 : 5;
    slider.max = daniell ? 51 : 200;
    slider.step = daniell ? 2 : 1;
    slider.value = widths[method.value];
    el("widthValue").value = slider.value;
    el("smoothingHelp").textContent = daniell
      ? "A wider span averages more bins and smooths more."
      : "Including more lags generally smooths less and reveals finer detail.";
  }

  function requestSpectrum() {
    clearTimeout(editTimer);
    if (!requests.pending && !requests.failed && result?.spectrum) {
      Shiny.setInputValue("spectralEdit", {revision:requests.revision, editId:++spectralEdit, ...spectrumSettings()}, {priority:"event"});
    }
  }

  function showSpectralSummary() {
    const {spectrum, frequency, systemPeriod, peak, peakPeriod} = result;
    const names = {raw:"Raw periodogram", daniell:"Daniell", parzen:"Parzen", bartlett:"Bartlett"};
    const width = spectrum.method === "raw" ? "" : spectrum.method === "daniell"
      ? " · " + spectrum.bandwidth + (spectrum.bandwidth === 1 ? " bin" : " bins")
      : " · M = " + spectrum.bandwidth;
    el("estimateLabel").textContent = "Estimated peak · " + names[spectrum.method] + width;
    const rows = el("spectralSummary").tBodies[0].rows;
    const values = [[frequency,systemPeriod], [peak,peakPeriod], [spectrum.peak,spectrum.period]];
    values.forEach(([f,period],i) => {
      if (f == null) {
        rows[i].cells[1].textContent = rows[i].cells[2].textContent = "Unavailable";
        return;
      }
      rows[i].cells[1].textContent = f.toFixed(4);
      rows[i].cells[2].textContent = period == null ? "No finite period" : period.toFixed(2);
    });
  }

  function drawSpectrum() {
    if (!result?.spectrum) return;
    showSpectralSummary();
    const db = scale.value === "db";
    const density = db ? result.theory : result.theoryLinear;
    const estimate = result.spectrum[scale.value];
    const low = db ? 10*Math.floor(Math.min(-20,...density,...estimate)/10) : 0;
    const high = db ? 10*Math.ceil(Math.max(30,...density,...estimate)/10)
                    : 2*Math.ceil(Math.max(...density,...estimate)/2);
    const freq = axes("spec",0,.5,low,high,[0,.25,.5]);
    if (option("estimate").checked)
      freq(estimate.map((v,i) => [result.spectrum.frequency[i],v]),sample,1.3);
    if (option("theory").checked)
      freq(density.map((v,i) => [i/1000,v]),theory,2);
    if (option("system").checked)
      freq([[result.frequency,low],[result.frequency,high]],marker,1.7,[4,3]);
    if (option("peak").checked && result.peak != null)
      freq([[result.peak,low],[result.peak,high]],"#7944a6",2,[2,3]);
  }

  function applyMethod() {
    showBandwidth();
    requestSpectrum();
  }
  method.onchange = applyMethod;
  slider.oninput = () => {
    widths[method.value] = +slider.value;
    el("widthValue").value = slider.value;
    clearTimeout(editTimer);
    editTimer = setTimeout(requestSpectrum, 75);
  };
  scale.onchange = drawSpectrum;
  for (const input of controls.querySelectorAll('[type="checkbox"]')) input.onchange = drawSpectrum;
  Shiny.addCustomMessageHandler("spectralResult", data => {
    if (data.revision !== requests.revision || data.editId !== spectralEdit ||
        requests.failed || !result?.spectrum) return;
    if (data.category) {
      el("spectrumError").textContent = data.message;
      method.value = result.spectrum.method;
      widths[method.value] = result.spectrum.bandwidth;
      showBandwidth();
      return;
    }
    if (data.method !== method.value || data.width !== widths[method.value]) return;
    el("spectrumError").textContent = "";
    result.spectrum = data.spectrum;
    drawSpectrum();
  });
  showBandwidth();

  function render() {
    geometry();
    if (!result || !el("modelFailure").hidden) return;
    drawPaths();
    const {phi,acf,rho,stationary,positions} = result;
    const {rootReal, rootImag, reciprocal, frequency} = result;
    const rows = el("roots").tBodies[0];
    rows.replaceChildren();
    for (const sign of ["+", "−"]) {
      const row = rows.insertRow();
      row.insertCell().textContent = rootReal.toFixed(3) + " " + sign + " " + rootImag.toFixed(3) + "i";
      row.insertCell().textContent = reciprocal.toFixed(4);
      row.insertCell().textContent = sign + frequency.toFixed(4);
    }
    el("eq").textContent = "Xₜ = " + phi[0].toFixed(3) + " Xₜ₋₁ − " +
      Math.abs(phi[1]).toFixed(3) + " Xₜ₋₂ + aₜ";
    el("seed").textContent = "Seed " + result.seed;
    el("status").textContent = stationary ? "Stationary" :
      positions.includes("inside") ? "Roots inside the unit circle" : "Unit roots";
    el("spectralSummary").hidden = !stationary;
    if (!stationary) {
      for (const id of ["trace","acf","spec"]) {
        const p = surface(id);
        p.text("Stationary view paused",p.w/2,p.h/2);
      }
      el("metrics").textContent = "Move the roots outside the circle to resume.";
      return;
    }
    const trace = result.trace.slice(0,120);
    const limit = Math.ceil(Math.max(...trace.map(Math.abs)));
    const time = axes("trace",1,120,-limit,limit,[1,30,60,90,120]);
    time(trace.map((v,i) => [i+1,v]),sample,1.6);
    const lag = axes("acf",0,30,-1,1,[0,10,20,30]);
    acf.forEach((v,i) => lag([[i,0],[i,v]],sample,2));
    lag(rho.map((v,i) => [i,v]),theory,2);
    drawSpectrum();
    el("metrics").textContent = "Decay factor " + reciprocal.toFixed(3) + " per lag";
  }

  const presets = {
    noise: {
      r:1.25, a:60, method:"raw",
      instruction:"Generate a few new realizations. Watch the blue spikes and the green curve.",
      question:"Why do the spikes change so much while the green curve stays the same?"
    },
    smooth: {
      r:1.05, a:60, method:"daniell",
      instruction:"Increase the span from 1 to 51 bins. Compare the blue peak with the green one.",
      question:"At what span does smoothing start to hide the shape of the peak?"
    },
    windows: {
      r:1.10, a:60, method:"parzen",
      instruction:"Switch between Parzen and Bartlett with the same 50-lag setting and the same sample.",
      question:"How do the peak height, peak width and smaller bumps away from the peak change?"
    },
    markers: {
      r:1.05, a:30, method:"daniell",
      instruction:"Move the radius toward 1.80. Compare the orange system frequency with the purple peak in the table and plot.",
      question:"With the angle fixed, does the highest point of the green curve stay at the system frequency?"
    },
    scale: {
      r:1.02, a:60, method:"daniell",
      instruction:"Switch between Linear and dB. Look at the smaller bumps on either side of the tall peak.",
      question:"Which features are easier to see on the dB scale?"
    }
  };
  const choices = document.querySelectorAll("[data-preset]");
  function runPreset(key) {
    if (requests.pending) return;
    clearTimeout(editTimer);
    const preset = presets[key];
    for (const button of choices) button.setAttribute("aria-pressed", button.dataset.preset === key);
    radius.value = preset.r;
    angle.value = preset.a;
    method.value = preset.method;
    scale.value = key === "scale" ? "linear" : "db";
    if (key === "windows") widths.parzen = widths.bartlett = 50;
    if (preset.method === "daniell") widths.daniell = key === "smooth" ? 1 : 7;
    for (const role of ["theory","estimate","system"]) option(role).checked = true;
    option("peak").checked = key === "markers";
    showBandwidth();
    el("exercise").hidden = false;
    el("startingPoint").textContent = "Start at radius " + preset.r.toFixed(2) + " and angle " + preset.a + "°";
    el("instruction").textContent = preset.instruction;
    el("question").textContent = preset.question;
    const steps = el("steps");
    steps.replaceChildren();
    function step(label, action) {
      const button = document.createElement("button");
      button.textContent = label;
      button.onclick = () => {if (!requests.pending) action();};
      steps.append(button);
    }
    if (key === "noise") {
      step("New realization", () => el("fresh").click());
      steps.firstChild.dataset.addSample = "true";
    } else if (key === "smooth") {
      for (const span of [1,3,7,15,31,51]) step(span + (span === 1 ? " bin" : " bins"), () => {
        method.value = "daniell";
        widths.daniell = span;
        applyMethod();
      });
    } else if (key === "windows") {
      for (const name of ["Parzen","Bartlett"]) step(name, () => {
        method.value = name.toLowerCase();
        widths[method.value] = 50;
        applyMethod();
      });
    } else if (key === "markers") {
      for (const r of [1.05,1.25,1.50,1.80]) step(r.toFixed(2), () => {
        if (+radius.value !== r) {radius.value = r; send();}
      });
    } else {
      step("Linear", () => {scale.value = "linear"; drawSpectrum();});
      step("dB", () => {scale.value = "db"; drawSpectrum();});
    }
    if (result?.radius !== preset.r || result.angle !== preset.a) {
      send();
    } else {
      updateControls();
      if (result.spectrum.method !== method.value || result.spectrum.bandwidth !== widths[method.value])
        requestSpectrum();
      else drawSpectrum();
    }
  }
  for (const button of choices) {
    button.setAttribute("aria-pressed", "false");
    button.onclick = () => runPreset(button.dataset.preset);
  }

  function send(add = 0, reset = false) {
    Object.assign(model.factors[0], {radius:+radius.value, angle_degrees:+angle.value});
    const request = requests.begin(model, add, reset);
    if (!request) return;
    clearTimeout(editTimer);
    controls.disabled = true;
    el("retryModel").disabled = true;
    updateControls();
    geometry();
    Shiny.setInputValue("model",{...request,...spectrumSettings()}, {priority:"event"});
  }
  el("retryModel").onclick = () => {
    const retry = requests.failed;
    if (retry) send(retry.add, retry.reset);
  };
  Shiny.addCustomMessageHandler("result", data => {
    if (!requests.accept(data)) return;
    const failed = !!requests.failed;
    el("modelFailure").hidden = !failed;
    document.querySelector(".right").hidden = document.querySelector(".overlay").hidden = failed;
    el("spectrumError").textContent = "";
    if (failed) {
      el("status").textContent = data.stationary ? "Stationary" : "Model not accepted";
      el("eq").textContent = "";
      el("failureMessage").textContent = data.message + " Results are unavailable.";
      el("retryModel").disabled = false;
      updateControls();
      return;
    }
    el("upperModel").textContent = upperModelLabel(data.phi);
    controls.disabled = !data.spectrum;
    result = data;
    refreshEnsemble();
    render();
  });
  el("restorePaths").onclick = () => {
    el("individual").checked = true;
    el("soloPath").checked = false;
    drawPaths();
    el("individual").focus();
  };
  for (const input of layers) input.onchange = drawPaths;
  el("compareScale").onchange = pathScale.onchange = drawPaths;
  processChoice.onchange = () => {
    showLesson(null);
    refreshEnsemble();
    drawPaths();
  };
  el("clearPaths").onclick = () => {
    const latest = pairs.get(result.seed);
    pairs.clear();
    pairs.set(result.seed, latest);
    refreshEnsemble();
    drawPaths();
  };
  $(document).on("shiny:connected",() => send());
  radius.oninput = angle.oninput = () => send();
  el("reset").onclick = () => {
    showLesson(null);
    el("ensembleLessons").open = false;
    el("exercise").hidden = true;
    el("steps").replaceChildren();
    for (const button of choices) button.setAttribute("aria-pressed", "false");
    radius.value=1.25; angle.value=60;
    method.value = defaultMethod;
    scale.value = "db";
    Object.assign(widths, defaults);
    for (const input of controls.querySelectorAll('[type="checkbox"]')) input.checked = input.defaultChecked;
    showBandwidth();
    picker.reset();
    processChoice.value = "ar";
    timeMode.value = "cumulative";
    el("compareScale").value = "independent";
    setTab(tabs[0]);
    pathScale.value="theoretical";
    timeChoice.value = timeChoice.defaultValue;
    gaussian.checked = pairedGaussian.checked = true;
    varianceScale.value = "linear";
    for (const input of varianceLayers) input.checked = true;
    for (const input of layers) input.checked = input.defaultChecked;
    send(0, true);
  };
  for (const button of addButtons) {
    button.onclick = () => {
      const count = +button.dataset.add;
      if (requests.pending || !paths.size || paths.size + count > maxPaths) return;
      send(count);
    };
  }
  el("closer").onclick = () => {radius.value=1.05; send();};
  function move(event) {
    const rect = plane.getBoundingClientRect();
    const x = 4*((event.clientX-rect.left)/rect.width-.5);
    const y = 4*Math.abs((event.clientY-rect.top)/rect.height-.5);
    radius.value = Math.hypot(x,y);
    angle.value = Math.atan2(y,x)*180/Math.PI;
    geometry();
  }
  plane.onpointerdown = e => {plane.setPointerCapture(e.pointerId); dragging=true; move(e);};
  plane.onpointermove = e => {if (dragging) move(e);};
  plane.onlostpointercapture = () => {dragging=false; send();};
  new ResizeObserver(render).observe(el("trace"));
});
