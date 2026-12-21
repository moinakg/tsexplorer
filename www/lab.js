$(function () {
  const el = id => document.getElementById(id);
  const radius = el("radius"), angle = el("angle"), plane = el("plane");
  const sample = "#5062bf", theory = "#007970", marker = "#bf651b";
  const grid = "#d7e1e7";
  let seed = 35, result, dragging = false;

  const maxPaths = 500;
  const addButtons = document.querySelectorAll("[data-add]");
  let revision = 0, pending = false;
  const pathScale = el("pathScale");
  const layers = document.querySelectorAll(".layers input");
  const paths = new Map();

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
      button.disabled = pending || !paths.size || +button.dataset.add > remaining;
    }
    for (const button of choices) button.setAttribute("aria-disabled", pending);
    for (const button of el("steps").children) {
      button.disabled = !paths.size || (button.dataset.addSample && !remaining);
      button.setAttribute("aria-disabled", pending || button.disabled);
    }
    el("clearPaths").disabled = pending || paths.size < 2;
    el("capacity").textContent = remaining === 0
      ? "Limit of " + maxPaths + " reached. Choose Keep latest only to make room."
      : remaining < 50 ? "Room for " + remaining + " more before the limit of " + maxPaths + "." : "";
  }

  const timeChoice = document.querySelector(".timeChoice input");
  const gaussian = document.querySelector(".densityToggle input");
  const track = el("cursorTrack");
  let stats, hist;

  function refreshEnsemble() {
    const rows = Array.from(paths.values());
    stats = ensembleStats(rows);
    hist = rows.length ? marginalHistograms(rows, 4 * result.sd, Math.max(...result.gaussian)) : null;
  }

  function drawDistribution() {
    const t = +timeChoice.value - 1;
    timeChoice.disabled = gaussian.disabled = track.hidden = !hist;
    el("timeValue").value = t + 1;
    el("cursor").style.left = 100*t/499 + "%";
    const {ctx,w,h,line,text} = surface("histogram");
    const cells = el("moments").querySelectorAll("td");
    el("tails").textContent = "";
    el("sampleNote").textContent = "";
    if (!hist) {
      cells.forEach(cell => cell.textContent = "—");
      text("Stationary view paused",w/2,h/2);
      return;
    }

    const sd = stats.sd?.[t];
    const moments = [stats.mean[t], 0, sd == null ? null : sd*sd, result.variance, sd, result.sd];
    cells.forEach((cell,i) => cell.textContent = moments[i] == null ? "—" : moments[i].toFixed(3));
    const {limit,peak,columns} = hist;
    const {density,outside} = columns[t];
    const rug = paths.size <= 30;
    el("sampleNote").textContent = (rug ? "Short marks show individual values. " : "") +
      (paths.size === 1 ? "Sample variance and SD need two or more paths." : "Statistics include all " + paths.size + " values.");
    if (outside) el("tails").textContent = outside + " of " + paths.size + " values outside the histogram range.";

    const left = 48, width = w-left-20, base = h-30;
    const X = fraction => left + fraction*width;
    const Y = value => base - value/peak*(base-24);
    text("Density",left,13,"left");
    for (const y of [0,peak/2,peak]) {
      line([[left,Y(y)],[X(1),Y(y)]]);
      text(y.toFixed(3),left-6,Y(y)+4,"right");
    }
    for (const x of [-1,0,1]) text((limit*x).toFixed(2),X((x+1)/2),h-6);
    ctx.fillStyle = "#5062bf99";
    density.forEach((v,i) => ctx.fillRect(X(i/density.length),Y(v),width/density.length-1,base-Y(v)));
    if (gaussian.checked) {
      const curve = result.gaussian;
      line(curve.map((v,i) => [X(i/(curve.length-1)),Y(v)]),theory,2.5);
    }
    if (rug) {
      for (const path of paths.values()) {
        if (Math.abs(path[t]) > limit) continue;
        const x = X((path[t]/limit+1)/2);
        line([[x,base],[x,base+8]],"#253786",2);
      }
    }
  }

  function selectTime(event) {
    const box = track.getBoundingClientRect();
    timeChoice.value = 1 + Math.round(499*(event.clientX-box.left)/box.width);
    drawDistribution();
  }
  track.onpointerdown = event => {
    track.setPointerCapture(event.pointerId);
    selectTime(event);
  };
  track.onpointermove = event => {
    if (track.hasPointerCapture(event.pointerId)) selectTime(event);
  };
  timeChoice.oninput = gaussian.onchange = drawDistribution;

  function drawPaths() {
    drawDistribution();
    const count = paths.size;
    updateControls();
    el("pathCount").textContent = count + (count === 1 ? " realization" : " realizations") +
      (count ? " · Latest seed " + result.seed : "");
    pathScale.disabled = !count;
    for (const input of layers) input.disabled = !count || (input.id === "band" && count < 2);
    el("bandHint").textContent = count === 1 ? "Add another realization to estimate the ensemble SD." : "";
    el("outside").textContent = "";
    el("pathSD").textContent = count ? "Theoretical SD " + result.sd.toFixed(3) : "";
    if (!count) return;

    const showBand = el("band").checked && stats.sd;
    const fixed = pathScale.value === "theoretical";
    let limit = fixed ? 4 * result.sd : 0;
    let outside = 0;
    for (const values of paths.values()) {
      for (const value of values) {
        if (!fixed) limit = Math.max(limit, Math.ceil(Math.abs(value)));
        else if (Math.abs(value) > limit) outside++;
      }
    }
    if (outside) {
      el("outside").textContent = outside + (outside === 1 ? " observation lies" : " observations lie") +
        " outside the visible range. Choose Auto to see all values.";
    }
    if (!fixed && showBand) {
      stats.mean.forEach((m,i) => { limit = Math.max(limit, Math.ceil(Math.abs(m) + stats.sd[i])); });
    }
    const plot = axes("paths", 1, 500, -limit, limit, [1, 100, 200, 300, 400, 500], true);
    if (showBand) plot.band(stats.mean, stats.sd);
    if (el("individual").checked) {
      const faded = "rgba(80,98,191," + Math.min(.38, 1 / Math.sqrt(count)) + ")";
      for (const [key, values] of paths) {
        const latest = key === result.seed;
        plot(values.map((v,i) => [i+1,v]), latest ? "#253786" : faded, latest ? 1.6 : 1);
      }
    }
    if (el("bounds").checked) {
      for (const y of [-result.sd, result.sd]) plot([[1,y],[500,y]], theory, 2, [2,4]);
    }
    if (el("average").checked) plot(stats.mean.map((v,i) => [i+1,v]), "#c34d00", 2.3);
    if (el("zero").checked) plot([[1,0],[500,0]], "#004b40", 2, [12,5]);
  }

  const controls = el("spectralControls");
  const option = role => controls.querySelector('[data-role="' + role + '"]');
  const method = option("method"), scale = option("scale");
  const slider = controls.querySelector('input[type="range"]');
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
    if (!pending && result?.spectrum) {
      Shiny.setInputValue("spectralEdit", {revision,...spectrumSettings()}, {priority:"event"});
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
    if (option("peak").checked)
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
    if (data.revision !== revision || data.method !== method.value ||
        data.width !== widths[method.value]) return;
    result.spectrum = data.spectrum;
    drawSpectrum();
  });
  showBandwidth();

  function render() {
    geometry();
    if (!result) return;
    drawPaths();
    const {phi,acf,rho,radius:r} = result;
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
    el("status").textContent = r > 1 ? "Stationary" :
      r === 1 ? "Unit roots" : "Roots inside the unit circle";
    el("spectralSummary").hidden = r <= 1;
    if (r <= 1) {
      for (const id of ["trace","acf","spec","paths"]) {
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
    if (pending) return;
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
      button.onclick = () => {if (!pending) action();};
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

  function send(count = 1) {
    clearTimeout(editTimer);
    controls.disabled = true;
    pending = true;
    updateControls();
    geometry();
    Shiny.setInputValue("model",{r:+radius.value,a:+angle.value,s:seed,count,revision:++revision,...spectrumSettings()}, {priority:"event"});
  }
  Shiny.addCustomMessageHandler("result", data => {
    if (data.revision !== revision) return;
    pending = false;
    controls.disabled = !data.spectrum;
    if (!result || result.radius !== data.radius || result.angle !== data.angle ||
        data.seed < result.seed) paths.clear();
    if (data.earlier) {
      const first = data.seed - data.earlier.length;
      data.earlier.forEach((values,i) => paths.set(first+i, values));
      delete data.earlier;
    }
    if (data.trace) paths.set(data.seed, data.trace);
    result = data;
    refreshEnsemble();
    render();
  });
  for (const input of layers) input.onchange = drawPaths;
  pathScale.onchange = drawPaths;
  el("clearPaths").onclick = () => {
    paths.clear();
    paths.set(result.seed, result.trace);
    refreshEnsemble();
    drawPaths();
  };
  $(document).on("shiny:connected",() => send());
  radius.oninput = angle.oninput = () => send();
  el("reset").onclick = () => {
    el("exercise").hidden = true;
    el("steps").replaceChildren();
    for (const button of choices) button.setAttribute("aria-pressed", "false");
    radius.value=1.25; angle.value=60; seed=35;
    method.value = "daniell";
    scale.value = "db";
    Object.assign(widths, defaults);
    for (const input of controls.querySelectorAll('[type="checkbox"]')) input.checked = input.defaultChecked;
    showBandwidth();
    pathScale.value="theoretical";
    timeChoice.value = timeChoice.defaultValue;
    gaussian.checked = true;
    for (const input of layers) input.checked = input.defaultChecked;
    send();
  };
  for (const button of addButtons) {
    button.onclick = () => {
      const count = +button.dataset.add;
      if (pending || !paths.size || paths.size + count > maxPaths) return;
      seed += count;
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
