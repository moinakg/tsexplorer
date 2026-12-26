// One instance per Shiny page. Only a completed request advances the seed.
function modelRequests() {
  const pairs = new Map();
  let revision = 0, latest = 35, request, pending = false;

  function begin(r, a, add = 0, reset = false) {
    if (add && pending) return null;
    // A repeated geometry event must not invalidate an in-flight batch.
    const same = request && request.r === r && request.a === a;
    if (same && !add && !reset) return null;
    pending = true;
    request = {r, a, replace: reset || !same};
    return {r, a, s: reset ? 35 : latest + add, count: add || 1, revision: ++revision};
  }

  function accept(data) {
    if (!pending || data.revision !== revision) return false;
    pending = false;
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

  return {begin, accept, pairs, get pending() {return pending;}, get revision() {return revision;}};
}

// Shiny may serialize a length-one vector as a scalar. Zero lags still count.
function upperModelLabel(phi) {
  return "Upper model · AR(" + (Array.isArray(phi) ? phi.length : 1) + ")";
}
