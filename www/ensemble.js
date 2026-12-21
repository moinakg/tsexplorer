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
  const sd = paths.length > 1 ? sums.map(s => Math.sqrt(s / (paths.length - 1))) : null;
  return {mean, sd};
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
