// Only mathematical fields travel to R. Keep display order and IDs on the
// wire, but sort a separate copy without IDs to compare models exactly.
function factorPayload(model) {
  const factors = model.factors.map(f => {
    const {id,type} = f;
    return type === "real" ? {id,type,root:f.root} :
      {id,type,radius:f.radius,angle_degrees:f.angle_degrees};
  });
  return {factors, innovation_variance:model.innovation_variance, n:model.n};
}

function modelKey(model) {
  const terms = model.factors.map(f => f.type === "real" ?
    ["real", f.root] : [f.type, f.radius, f.angle_degrees]);
  // JSON numbers retain full precision. All angles on the wire are degrees.
  return JSON.stringify([model.innovation_variance, terms.map(t => JSON.stringify(t)).sort()]);
}

// Only a completed request advances the seed. A failed request leaves the
// accepted ensemble intact, but cannot block a retry of identical geometry.
function modelRequests() {
  const pairs = new Map();
  let revision = 0, latest = 35, accepted, pending, failed;

  function begin(model, add = 0, reset = false) {
    if (add && pending) return null;
    const payload = factorPayload(model);
    const key = modelKey(payload);
    const matches = other => other && other.key === key && other.n === payload.n;
    if (!add && !reset && !failed && matches(pending || accepted)) return null;
    // A genuine edit starts from the last accepted seed, even during a batch.
    pending = {key, n:payload.n, add, reset, replace:reset || !matches(accepted)};
    failed = null;
    return {...payload, seed:reset ? 35 : latest + add, count:add || 1, revision:++revision};
  }

  function accept(data) {
    if (!pending || data.revision !== revision) return false;
    const request = pending;
    pending = null;
    if (data.category) {
      failed = request;
      return true;
    }
    accepted = request;
    latest = data.seed;
    if (request.replace) pairs.clear();
    if (data.earlier) {
      const first = data.seed - data.earlier.length;
      data.earlier.forEach((ar,i) => pairs.set(first+i, {
        ar, walk:data.earlierWalk[i], level:data.earlierLevel[i]
      }));
      delete data.earlierLevel;
      delete data.earlierWalk;
      delete data.earlier;
    }
    if (data.trace) pairs.set(data.seed, {ar:data.trace, walk:data.walk, level:data.level});
    return true;
  }

  return {begin, accept, pairs, get pending() {return !!pending;},
          get failed() {return failed;}, get revision() {return revision;}};
}

// Shiny may serialize a length-one vector as a scalar. Zero lags still count.
function upperModelLabel(phi) {
  return "Upper model · AR(" + (Array.isArray(phi) ? phi.length : 1) + ")";
}
