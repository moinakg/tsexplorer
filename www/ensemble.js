// Each column is one observation time across independent paths.
function ensembleStats(paths) {
  if (!paths.length) return null;
  const mean = Array(paths[0].length).fill(0);
  const sums = mean.slice();
  paths.forEach((path, j) => {
    path.forEach((x, t) => {
      const delta = x - mean[t];
      mean[t] += delta / (j + 1);
      sums[t] += delta * (x - mean[t]);
    });
  });
  const variance = paths.length > 1 ? sums.map(s => s / (paths.length - 1)) : null;
  const sd = variance ? variance.map(Math.sqrt) : null;
  return {mean, variance, sd};
}

// Use the same bins and density axis at every time for this ensemble.
function marginalHistograms(paths, limit, peak, bins = 20) {
  const width = 2 * limit / bins;
  const columns = paths[0].map(() => ({density: Array(bins).fill(0), outside: 0}));
  for (const path of paths) {
    path.forEach((x, i) => {
      if (Math.abs(x) > limit) columns[i].outside++;
      else {
        const bin = Math.min(bins - 1, Math.floor((x + limit) / width));
        columns[i].density[bin]++;
      }
    });
  }
  for (const {density} of columns) {
    for (let k = 0; k < bins; k++) {
      density[k] /= paths.length * width;
      peak = Math.max(peak, density[k]);
    }
  }
  return {columns, limit, peak};
}

// In fixed mode the walk reference SD is evaluated at the final observation.
function ensembleLimit(paths, stats, referenceSD, fixed, band, bounds) {
  if (fixed) return 4 * referenceSD;
  let maximum = bounds ? referenceSD : 0;
  for (const values of paths.values()) {
    for (const value of values) maximum = Math.max(maximum, Math.abs(value));
  }
  if (band && stats.sd) {
    stats.mean.forEach((m,i) => { maximum = Math.max(maximum, Math.abs(m) + stats.sd[i]); });
  }
  return Math.max(1, Math.ceil(maximum));
}

// Limits are in display coordinates. Tick labels stay in variance units.
function varianceLimits(series, log) {
  let min = Infinity, max = 0, hasZero = false;
  for (const values of series) {
    for (const v of values) {
      if (v > 0) min = Math.min(v,min);
      else if (log && v === 0) hasZero = true;
      max = Math.max(max,v);
    }
  }
  if (!log) {
    const high = Math.max(1,Math.ceil(max));
    return {low:0,high,ticks:[0,high/2,high],hasZero};
  }
  if (!max) return {ticks:[],hasZero};
  const low = Math.floor(Math.log10(min));
  const high = Math.max(low+1, Math.ceil(Math.log10(max)));
  const ticks = [];
  for (let i = low; i <= high; i += Math.ceil((high-low)/6)) ticks.push(Number("1e" + i));
  return {low,high,ticks,hasZero};
}
