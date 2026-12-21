$(function () {
  const el = id => document.getElementById(id);
  const radius = el("radius"), angle = el("angle"), plane = el("plane");
  const sample = "#5062bf", theory = "#007970", marker = "#bf651b";
  const grid = "#d7e1e7";
  let seed = 35, result, dragging = false;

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

  function axes(id, x0, x1, low, high, ticks) {
    const {w,h,line,text} = surface(id);
    const X = x => 36+(x-x0)*(w-52)/(x1-x0);
    const Y = y => 12+(high-y)*(h-42)/(high-low);
    for (const y of [low,(low+high)/2,high]) {
      line([[36,Y(y)],[w-16,Y(y)]]);
      text(y,30,Y(y)+4,"right");
    }
    ticks.forEach(x => text(x,X(x),h-8));
    return (points,...style) => line(points.map(([x,y]) => [X(x),Y(y)]),...style);
  }

  function drawPaths() {
    const count = paths.size;
    el("clearPaths").disabled = count < 2;
    el("pathCount").textContent = count === 1 ? "1 realization" : count + " realizations";
    if (!count) return;

    let limit = 0;
    for (const values of paths.values()) {
      limit = Math.max(limit, Math.ceil(Math.max(...values.map(Math.abs))));
    }
    const plot = axes("paths", 1, 500, -limit, limit, [1, 100, 200, 300, 400, 500]);
    const faded = "rgba(80,98,191," + Math.min(.38, 1 / Math.sqrt(count)) + ")";
    for (const [key, values] of paths) {
      const latest = key === result.seed;
      plot(values.map((v,i) => [i+1,v]), latest ? "#253786" : faded, latest ? 1.6 : 1);
    }
  }

  function render() {
    geometry();
    if (!result) return;
    drawPaths();
    const {phi,acf,rho,estimate,radius:r,angle:a,theory:density} = result;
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
    const low = 10*Math.floor(Math.min(-20,...density,...estimate)/10);
    const high = 10*Math.ceil(Math.max(30,...density,...estimate)/10);
    const freq = axes("spec",0,.5,low,high,[0,.25,.5]);
    freq(estimate.map((v,i) => [(i+1)/500,v]),sample,1.3);
    freq(density.map((v,i) => [i/1000,v]),theory,2);
    freq([[frequency,low],[frequency,high]],marker,1.7,[4,3]);
    el("metrics").textContent = "Root period " + (360/a).toFixed(2) +
      " observations · Decay factor " + reciprocal.toFixed(3) + " per lag";
  }

  function send(priority = "immediate") {
    geometry();
    Shiny.setInputValue("model",{r:+radius.value,a:+angle.value,s:seed}, {priority});
  }
  Shiny.addCustomMessageHandler("result", data => {
    if (!result || result.radius !== data.radius || result.angle !== data.angle ||
        data.seed < result.seed) paths.clear();
    if (data.trace) paths.set(data.seed, data.trace);
    result = data;
    render();
  });
  el("clearPaths").onclick = () => {
    paths.clear();
    paths.set(result.seed, result.trace);
    drawPaths();
  };
  $(document).on("shiny:connected",() => send());
  radius.oninput = angle.oninput = () => send();
  el("reset").onclick = () => {radius.value=1.25; angle.value=60; seed=35; send();};
  el("addPath").onclick = el("fresh").onclick = () => {seed++; send("event");};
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
