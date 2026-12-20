#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
if ! command -v Rscript >/dev/null || ! Rscript -e 'quit(status = as.integer(!requireNamespace("shiny", quietly=TRUE)))'; then
  echo "Install dependencies in Ubuntu with: sudo apt update && sudo apt install r-base r-cran-shiny" >&2
  exit 1
fi
exec Rscript -e 'shiny::runApp(".", host="127.0.0.1", port=3838, launch.browser=FALSE)'
