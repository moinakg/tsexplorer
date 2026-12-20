# Time Series Explorer — Infrastructure decision

Status: MVP runtime, hosting provider, compute baseline and stateless recovery approach selected; remaining implementation details proposed. The local prototype runs on Ubuntu with R and Shiny. Containerization and hosted deployment are planned.  
Decision date: November 4, 2026 (America/Los_Angeles).  
Repository: https://github.com/moinakg/tsexplorer  
Intended repository path: `docs/architecture/infrastructure.md`

## 1. Decision and scope

Develop in the existing Windows/WSL2 Ubuntu environment. Use R Shiny with a project-specific `renv` library, and make a Docker image the deployment artifact. For the first public release, deploy to a DigitalOcean General Purpose Droplet with **4 dedicated vCPUs, 16 GiB RAM and 50 GiB SSD**, using Docker Compose and Caddy for HTTPS. Budget **$130/month**, before taxes and operator time. Build and test in GitHub Actions; publish versioned images to GitHub Container Registry (GHCR).

**MVP runtime decision (December 17, 2026).** Build the interactive application in R Shiny. Existing R time-series examples provide reference results for roots, diagnostics and forecasts. Use a single R runtime in the production image. Python may prepare versioned datasets offline for engineering case studies.

Start the prototype with one R application process; validate two session-affine app containers for the public release, then increase to four only if load tests justify it. Four CPUs do not automatically make one synchronous R process execute four calculations concurrently. The 4-vCPU/16-GB baseline reflects the owner’s requested configuration; it is not a measured minimum requirement.

**Owner decision (November 4, 2026): DigitalOcean General Purpose is selected with 4 dedicated vCPUs and 16 GiB RAM. Predictable sustained CPU availability and avoiding burst-capacity budgeting are the deciding factors. AWS Lightsail is not selected despite its lower price.**

This decision prioritizes predictable cost, ordinary Linux/R compatibility, reproducible deployments, and control over future engineering examples. If operating-system maintenance becomes a distraction, use **Posit Connect Cloud Basic ($19/month base)** for a limited public pilot, or **Render ($225/month for 4 CPU/16 GB)** when managed Docker deployment is preferred. These alternatives have different limits; they are not equivalent always-on capacity offers.

Assumptions for the MVP:

- A public educational application with simulations, ACF/PACF, spectra, polynomial-root exploration, modest model fitting and forecasting.
- Curated small datasets; anonymous sessions; no accounts, billing, database, durable uploads or arbitrary user-supplied R code.
- Initially 10–20 connected sessions and a few users actively computing at a time. These are design targets, not observed demand or benchmark results.
- Occasional restarts and loss of in-memory session state are acceptable. This is not initially a high-availability service.
- Larger model searches, bootstrap experiments and production-scale telemetry analysis are later features with separate compute budgets.

Project code is distributed under the [Apache License, Version 2.0](../../LICENSE). Sizing remains provisional until load testing.

## 2. Hosting and monthly cost comparison

USD monthly list prices checked November 4, 2026. Excludes taxes, labor and promotional credits. Resource figures are VM allocations or managed-plan ceilings, not guaranteed application throughput. Sources [1]–[7], [16]–[17].

| Option | Representative resources / limits | Monthly base | Tradeoff and role |
|---|---|---:|---|
| Existing WSL2 laptop | Development allocation suggested below | $0 incremental hosting | Best for development; not a public production server |
| DigitalOcean small pilot | 1 shared vCPU, 2 GiB, 50 GiB SSD | $12 | Cheap container pilot; limited memory and computation headroom |
| DigitalOcean smaller reference | 2 shared vCPUs, 4 GiB, 80 GiB SSD | $24 | Cost comparison only; below the selected baseline |
| **DigitalOcean selected** | **4 dedicated vCPUs, 16 GiB, 50 GiB SSD; 5,000 GiB transfer** | **$126** | General Purpose tier; predictable compute, owner maintains the host |
| AWS Lightsail Linux with public IPv4 | 4 vCPUs, 16 GB, 320 GB SSD, 6 TB transfer | $84 | Lower-cost exact-size alternative; burstable CPU, 40% baseline [16][17] |
| DigitalOcean smaller-memory reference | 4 shared vCPUs, 8 GiB, 160 GiB SSD | $48 | Below selected RAM baseline; still one host and failure domain |
| Render Docker web service | 1 CPU, 2 GB | $25 | Managed runtime and TLS; service compute is separate from any paid workspace, bandwidth or other charges |
| Render selected-size service | 4 CPU, 16 GB | $225 | Managed Docker alternative at the requested size |
| Posit Connect Cloud Free | Up to 1 CPU / 4 GB; public GitHub; 20 usage credits shown in current plan variant | $0 | Short demos; quota exhaustion can stop the app |
| Posit Connect Cloud Basic | Up to 2 CPU / 8 GB; 25 apps | $19 | Convenient R-native pilot; confirm current credit allowance at signup |
| Posit Connect Cloud Enhanced | Up to 4 CPU / 16 GB; custom domain | $59 | Managed sharing/domain features; confirm current credit allowance |
| shinyapps.io Free / Starter / Basic | 25 / 100 / 500 active hours respectively | $0 / $13 / $49 | Existing-service comparison only; avoid a new long-term dependency given announced migration |
| GitHub Pages + Shinylive | Static files, R executes in the visitor's browser | $0 hosting within applicable public Pages limits | Candidate for isolated lessons; package compatibility and browser performance must be proven |

**Managed-hosting pricing caveat:** Posit's retrieved plan pages disagree on legacy “active hours” versus newer “usage credits.” Enhanced appears with 500 hours in one view and 200 credits in another. Do not equate these units or treat these plans as unlimited. Current usage documentation defines credits/hour as `0.75 × CPUs + 0.25 × memory_GB`, based on configured maxima. Thus 2 CPU/4 GB costs 2.5 credits per active hour; 100 hypothetical credits would cover 40 hours, excluding publishing. Free-plan enforcement starts with usage periods beginning on/after November 1, 2026; paid enforcement is planned for 2027. Confirm allowances and overage prices before subscribing. [4][5]

Posit documents migration of shinyapps.io accounts to Connect Cloud during 2027, and currently describes Connect Cloud as one instance per application. Future horizontal scaling is not an available feature on which this design relies. [6]

GitHub Pages cannot run a conventional server-side Shiny application. Shinylive exports a browser-executed application to static files; test every required R package and browser memory use before choosing it. It is particularly interesting later for a self-contained Root Geometry Explorer, but is not the default platform for the full application. [10]

Lightsail is retained for comparison only and was not selected because of burst budgeting: its $84 Linux/public-IPv4 bundle is cheaper than dedicated CPU, but CPU burst capacity must be monitored during sustained calculations. Its 40% baseline is not equivalent to four continuously dedicated cores. General EC2/GCP/Azure VMs and serverless containers remain future alternatives. Serverless deployment must account for long-lived Shiny connections, session routing, execution limits and reconnect behavior; request count alone is an inadequate cost model. Neither comparison includes VM backups under the selected stateless recovery approach.

### Recommended budget

| Item | Monthly allowance | Basis |
|---|---:|---|
| Production VM | $126.00 | Listed 4-vCPU/16-GiB General Purpose plan [1] |
| VM backups | $0 | Disabled; rebuild the disposable host from versioned configuration and release images |
| Domain | $1–2 | Planning allowance for a $12–24 annual renewal, not a registrar quote |
| TLS | $0 | Automated certificate configuration |
| GitHub CI + public GHCR image | $0 expected | Standard public-repository runners and current registry policy; keep retention bounded [8][9] |
| Monitoring | $0 initially | Host metrics/logs and a free external uptime check; no paid telemetry stack |
| **Expected baseline** | **$127–128** | **Reserve $130/month for the initial budget** |
| Optional separate 2-GiB staging VM | +$12 | No backups; only if kept for the full month |
| Full-size staging VM | +$126 | Optional; duplicates production size for a full month |
| Lightsail comparison, including domain | $85–86 estimated total | $84 compute + $1–2 domain; no snapshots [16] |

A permanent small staging host brings the baseline to about $139–140/month; it is suitable for functional checks, not production capacity testing. Full-size permanent staging brings it to about $253–254/month. Initially use local staging with production-like resource limits and a temporary remote acceptance host when needed. A stopped VM is not assumed to be free: destroy temporary infrastructure when finished, including separately billable resources. Domain fees are normally annual cash payments; the table amortizes them. Egress overages, additional storage and paid monitoring are outside the baseline. Set billing alerts; alerts are not a hard spending cap.

Self-hosting also costs maintenance time: reserve an estimated 1–2 hours/month after setup, plus incident time. This is an owner-effort allowance, not a provider guarantee. If that burden interferes with application development, the managed-service premium may be worthwhile.

## 3. Resource model and concurrency

Distinguish **connected sessions**, **interactive users**, and **simultaneously executing computations**. Ten people reading plots are inexpensive compared with ten people launching model searches together. Session memory remains allocated even while users read.

A shared R process normally serializes synchronous work. A slow model fit can delay every session assigned to it. Multiple processes can exploit multiple CPUs but replicate package/data memory and require correct session routing. [11]

### Initial engineering estimates — not benchmarks

| Deployment | Connected-session test range | Simultaneous CPU-heavy work policy | Intended use |
|---|---:|---|---|
| 1 vCPU / 2 GiB | 3–10 | One bounded operation | Pilot |
| 2 vCPU / 4 GiB | 10–20 | One initially; two only with explicit process/worker design | Smaller reference only |
| **4 dedicated vCPU / 16 GiB** | **20–50; retain 20 as the first acceptance gate** | **Two app processes initially; up to four after testing** | **Selected baseline; no guaranteed capacity** |

Use this initial 16-GiB allocation: 2 GiB for host/proxy/monitoring, up to 10 GiB total for R app containers, 2 GiB reserved for bounded background computation if later introduced, and 2 GiB safety margin. Initially two app containers can each have a 5-GiB hard limit; four containers would need a smaller individual limit within the same total. Do not allocate the full 16 GiB to R.

Assume 0.3–0.8 GiB per warmed R process and 20–100 MiB incremental memory per ordinary session until measured. Two 0.6-GiB R processes plus 50 sessions at 0.05 GiB each consume about 3.7 GiB before transient fitting, caching and host overhead. Larger fits can copy matrices and raise peaks substantially. Extra RAM supports this headroom but does not establish CPU throughput. Replace estimates with RSS, container memory and representative fit peaks.

CPU demand estimate: `active users × operations/user/second × CPU seconds/operation`. Ten active users requesting a 0.1-CPU-second update every two seconds require about 0.5 CPU cores on average. Ten simultaneous two-second fits require 20 CPU-seconds and create a visible queue. Shared or burstable alternatives add CPU variability; even dedicated vCPUs do not eliminate application queueing.

### Workload controls

- Default simulated length 500–2,000; provisional hard limit 20,000 observations. Limit plotted points separately while retaining full allowed data for analysis.
- Bound model orders and search grids. Keep unbounded automated model selection, Monte Carlo batches and uploaded code out of the first public release.
- Debounce sliders around 150–300 ms; use an explicit Run action for expensive fits. Animate root geometry in the browser where practical, and recompute statistics after meaningful changes.
- Cache deterministic public examples by parameters, seed, algorithm version and dataset version; bound cache size. Keep session-specific mutable data inside the session.
- Set a provisional 15-minute idle policy with a visible warning and a way to export/recreate experiment parameters. Reading a lesson is legitimate inactivity; tune using feedback.
- If uploads are added, begin with CSV only, a 5-MB request limit and a 20,000-row validation limit; use session-isolated temporary storage and delete it afterward.
- A UI timeout does not reliably stop native computation. Tasks needing enforceable cancellation must run in a killable subprocess with a bounded queue and memory limit. Do not introduce a worker per session without a host-wide limit.

### Capacity acceptance gate

Record realistic sessions with `shinyloadtest`/`shinycannon` or equivalent browser-aware tests: root dragging, simulation, ACF/spectrum, fitting, forecast and download. Test 1, 5, 10, 20 and 40 sessions, including synchronized Run clicks, maximum inputs and a 60-minute soak. Run against the production-size container on the intended provider; a powerful laptop alone is insufficient.

Proposed pass criteria at 20 connected sessions: p95 ordinary updates under 500 ms, bounded fitting under 3 seconds, fewer than 1% failed operations, no OOM/restart, steady memory below 75% of host RAM and recovery after clients disconnect. These are product targets, not measurements. Capture p95 latency, queue delay, CPU, RSS, open sessions, errors and cold-start time. Reduce the public admission limit if these targets fail.

Scale when representative load repeatedly breaches the latency target or memory exceeds 75–80%, after profiling. A larger CPU count only helps if work can run across processes; memory or CPU upgrades alone do not fix blocking reactive design.

## 4. Windows / WSL2 local development

Use Ubuntu under WSL2. Keep the working copy under `~/src/tsexplorer`, rather than `/mnt/c`, for Linux file operations and bind mounts. Use VS Code with WSL integration; run Git, R and tests inside Ubuntu. An optional local-only RStudio Server container is reasonable if preferred, but adds no production requirement.

Suggested starting WSL budget: 24 GB RAM, six logical processors (if available), and 4 GB swap. This leaves room for the 4-vCPU/16-GB target plus development tools. These are adjustable ceilings, not reservations; if fewer processors are available, reduce the allocation. A local Docker memory cap does not reproduce a cloud VM’s CPU performance. Leave ample memory for Windows and existing notebooks. The initial app requires R and Shiny.

Use Docker Desktop's WSL2 backend with integration enabled for the Ubuntu distribution. Alternatively use Docker Engine inside WSL2; choose one daemon arrangement rather than installing competing setups. Docker Desktop permits personal and noncommercial open-source use without a paid subscription under its published terms. [12][13]

See the [local setup instructions](../../README.md) for the current prototype. The Docker and renv steps below describe the proposed release environment.

Choose an explicit supported R patch release when scaffolding, then use that release locally, in CI and in the image. Fast native-R development is acceptable; the container is the release reference. Bind development ports to localhost, and expose neither the IDE nor the Docker socket publicly.

## 5. Docker and dependency management

Use a versioned Rocker R base image pinned to an immutable digest. Record OS packages in the Dockerfile and R packages in `renv.lock`. Commit `.Rprofile`, `renv/activate.R` and `renv/settings.json`; exclude package libraries, caches, secrets and local datasets. `renv` captures R dependencies, while Docker captures the OS/runtime layer; neither makes external datasets immutable. [14]

Restore dependencies during image build, before copying frequently changing application code. Do not install packages at container startup. Build Linux amd64 initially. Use a non-root runtime user, a writable temporary directory, read-only application code, bounded log rotation and resource limits. Retain package notices and dataset provenance. Use one BLAS/OpenMP thread initially to avoid unexpected oversubscription.

Run Shiny on `0.0.0.0:3838` inside the container, reachable only on the private Compose network. Caddy listens publicly on 80/443, terminates TLS and proxies HTTP/WebSocket traffic to R. Persist Caddy certificate state in a named volume across routine container restarts. This volume is disposable on VM loss: reissue certificates after restoring DNS and connectivity, accounting for certificate-authority rate limits. It is not authoritative application data. The VM uses an Ubuntu LTS release; the container need not use the same distribution as the host.

Allow 10 GiB total for app containers on the 16-GiB VM, using the resource allocation in section 3. Start the prototype with one process; for public deployment validate two containers with cookie-based session affinity in the reverse proxy. Test all HTTP, WebSocket, download and reconnect paths against the same worker. Keep total CPU-heavy execution bounded to four processes, including any background workers; each app process and background pool competes for the same four CPUs.

An HTTP health check detects basic process availability; a synthetic browser check must also initialize a Shiny session and exercise a calculation. Configure restart-on-failure, and use a supervisor/watchdog or deployment logic to respond to unhealthy containers: Docker health status alone does not restart them.

Do not add Kubernetes, Redis, a database or ShinyProxy for the MVP. If multiple R containers become necessary, provide session affinity for requests belonging to each Shiny session and explicitly test reconnects/downloads. Do not assume an in-memory session can migrate between workers.

## 6. GitHub integration and CI/CD

Proposed files, to be implemented after the decision is accepted:

| Path | Responsibility |
|---|---|
| `app.R`, `R/`, `www/` | App entry point, modules, static assets |
| `renv.lock`, `renv/`, `.Rprofile` | Reproducible R environment metadata |
| `Dockerfile`, `.dockerignore` | Build and runtime environment |
| `compose.dev.yaml`, `compose.prod.yaml` | Local and production runtime configuration |
| `deploy/Caddyfile` | HTTPS/reverse proxy configuration |
| `deploy/bootstrap.sh` or equivalent declarative configuration | Recreate host packages, firewall and service setup on a fresh VM |
| `tests/testthat/`, `tests/shinytest2/` | Statistical and browser tests |
| `.github/workflows/ci.yaml` | Pull-request validation |
| `.github/workflows/release.yaml` | Trusted image publication and deployment |
| `docs/architecture/infrastructure.md` | This decision |
| `docs/operations/runbook.md` | Recovery, updates and rollback |

Pull requests run Linux R dependency restoration, linting, statistical correctness tests and browser smoke tests, followed by a container build/start check. Test AR roots, stationarity decisions, sign conventions and forecast outputs against known examples. Use appropriate numeric tolerances across environments. Keep expensive concurrency tests separate from every small PR.

Require CI before merging to `main`; use short-lived branches. Use standard Ubuntu GitHub-hosted runners. Cache by lockfile, R version and OS; retain routine artifacts for 7–14 days. Public standard runners are free, but larger runners and excess storage can incur charges. [8]

After a trusted merge, build one image, label it with the source commit, publish to `ghcr.io/moinakg/tsexplorer`, and record its digest. Test that image in staging and promote the **same digest** to production. Release tags are human-readable identifiers; digests are the deployment reference. Retain the current and at least two previously accepted images. GHCR currently offers free container-image storage and bandwidth. [9]

Production deployment starts as a maintainer-triggered workflow for a tested digest. Configure environment protection where available. Use a dedicated SSH deployment identity with a verified host key and a tightly scoped server-side deployment command; avoid an unrestricted root key. Docker access is privileged, so restrict what the deploy identity can execute. The command validates the image source/digest, pulls it, updates the service and checks health. Store secrets in GitHub environment secrets, never in images or the repository.

Fork PRs run without publishing/deployment credentials. Do not execute untrusted contribution code using `pull_request_target` with secrets. Grant `contents: read` by default and package-writing permission only to the publication job; pin third-party Actions to reviewed commit SHAs.

## 7. Development-to-production rollout

1. **Local foundation ($0 hosting):** select R version, create module skeleton, dependency lock and one vertical slice (Root Geometry Explorer plus a simulation). Test that a fresh clone restores and starts.
2. **Container parity ($0 hosting):** add the image, Compose and CI. Run locally with a 4-CPU/16-GiB environment budget and the application limits above. Verify statistics, browser behavior and bounded inputs.
3. **Acceptance pilot:** run the image on the intended 4-vCPU/16-GiB VM, initially restricting access while testing. Validate WebSockets, TLS, cold startup, concurrent sessions and memory reclamation. A short Connect Cloud demo is optional, not a required migration step.
4. **Public MVP (~$130/month):** use the tested digest; enable external monitoring and billing alerts; leave paid VM backups disabled. Publish measured limits and an issue-reporting route. Keep sessions disposable and offer parameter export.
5. **Growth:** profile first; move lightweight animation to the browser, cache public calculations, then add workers or increase RAM. Revisit managed hosting or multi-host infrastructure only when demand and operational effort justify it.

On the single host, deployments/reboots can disconnect users. Announce maintenance and keep it brief; do not promise zero downtime. Exported experiment parameters should be sufficient to recreate work. A rolling multi-host release with session draining is a later design.

Rollback: retain the previous digest and Compose configuration, redeploy that digest on a failed smoke test, then rerun the browser check. Session state is not restored. Keep all configuration versioned and document secret recreation separately.

## 8. Operations, recovery and decision gates

Permit public inbound 80/443 only; restrict SSH to administrative access. Do not publish container ports directly. Apply security updates regularly and rebuild images monthly or sooner for relevant vulnerabilities. Bound request sizes, computation and logs. Avoid arbitrary expression evaluation; accept numeric model parameters instead. Do not log uploaded contents or sensitive data.

Monitor availability, p95 user-operation latency, R process memory, CPU, disk usage and restart counts. Start disk alerts near 70% and critical alerts near 85%. Keep a small bounded image set on disk. Separate logs from durable user data; the MVP has no durable user data.

### Stateless service and disposable host

**Owner decision: no scheduled VM backups for the MVP.** The host must be replaceable from versioned source, provisioning scripts and release artifacts. No irreplaceable information may exist only on its disk.

Shiny still has transient, in-memory session state. “Stateless” here means no durable application state or user records on the server; it does not imply that active sessions survive a restart or can move freely between workers. Session affinity remains necessary with multiple app processes.

| Information | Authoritative location / recovery |
|---|---|
| Application, Dockerfile, Compose and proxy configuration | GitHub repository, tagged with each release |
| Host setup, firewall and service configuration | Versioned provisioning/bootstrap scripts; no undocumented manual setup |
| Deployed release and dependencies | Retained GHCR image digest plus source commit and lockfile; deploy the existing image first |
| Curated datasets | Bundle licensed, versioned copies in the image/repository, or use an independently retained artifact with checksum; a mutable download URL alone is insufficient |
| Domain and DNS | External provider account; record desired DNS configuration and update it for the replacement VM |
| Deployment credentials and any secrets | External secret store or password manager; recover or rotate them independently of the lost VM; never commit secrets |
| Sessions, uploaded working files, caches and local logs | Disposable; loss is accepted |
| Saved experiments | User-downloaded configuration containing model parameters, seed, dataset identity and app version; uploaded datasets must be retained by the user |
| TLS certificate files | Reusable locally during normal operation; reissuable after complete host loss |

Recovery procedure: create a replacement Droplet, apply the bootstrap configuration, retrieve the recorded release image, supply required credentials, start Compose, update DNS or reassign the configured address, establish HTTPS and run a browser smoke test. No disk restoration should be needed.

Retaining release images avoids depending on upstream package availability during an incident. Source and lockfiles support rebuilding, but do not guarantee that external registries and package archives remain available forever.

Provisional recovery-time objective: four hours when the maintainer is available, subject to provider, registry, DNS and certificate availability; no unattended recovery SLA. Active sessions and unexported work are lost. Test recovery on a fresh temporary VM with no access to the old disk before launch and after material deployment changes. Revisit persistence and backup requirements only if server-side saved projects, accounts or other durable user data are introduced.

### Before public deployment

- Hosting provider and compute baseline are settled: DigitalOcean General Purpose, 4 dedicated vCPUs and 16 GiB RAM. Retain the $130/month planning allowance; paid VM backups are excluded. Finalize the domain before provisioning.
- Select the initial R patch version and actual package list; verify build and dataset-license compatibility.
- Nonpersistent server storage is selected. Finalize the experiment export/import format and user-facing session-loss behavior.
- Settle the domain only when ready to publish; purchase no hosting before the container is useful.

Revisit this decision after initial load testing, before enabling expensive background experiments or accounts, and when provider pricing/usage rules change. This document proposes architecture; it does not claim benchmarked capacity or completed deployment.

## Sources

Official sources consulted November 4, 2026. Prices and plan terms should be rechecked when provisioning. Posit plan-page inconsistencies are recorded above rather than silently reconciled.

1. DigitalOcean Droplets: https://www.digitalocean.com/pricing/droplets
2. DigitalOcean backup pricing: https://www.digitalocean.com/pricing/backups
3. Render pricing: https://render.com/pricing and compute plans: https://render.com/docs/compute-plans
4. Posit Connect Cloud plans: https://connect.posit.cloud/plans and https://connect.posit.cloud/plans?feature=cpu&selectedPlan=current ; plan announcement: https://posit.co/blog/introducing-posit-connect-cloud-advanced-plan
5. Connect Cloud usage credits and enforcement: https://docs.posit.co/connect-cloud/user/usage.html
6. shinyapps.io migration and scaling differences: https://docs.posit.co/shinyapps.io/guide/migration/
7. shinyapps.io pricing: https://www.shinyapps.io/
8. GitHub Actions billing: https://docs.github.com/en/billing/concepts/product-billing/github-actions
9. GitHub Packages/GHCR billing: https://docs.github.com/en/billing/concepts/product-billing/github-packages
10. R Shinylive: https://posit-dev.github.io/r-shinylive/
11. Shiny scaling and tuning: https://shiny.posit.co/r/articles/improve/scaling-and-tuning/
12. Docker Desktop WSL2 integration: https://docs.docker.com/desktop/features/wsl/
13. Docker Desktop licensing: https://docs.docker.com/subscription-billing/desktop-license/
14. renv and Docker: https://rstudio.github.io/renv/articles/docker.html
15. Repository inspection: https://github.com/moinakg/tsexplorer and https://github.com/moinakg/tsexplorer/blob/main/LICENSE

16. AWS Lightsail pricing (Linux with public IPv4; IPv6-only pricing differs): https://aws.amazon.com/lightsail/pricing/
17. Lightsail CPU baseline and burst capacity: https://docs.aws.amazon.com/lightsail/latest/userguide/baseline-cpu-performance.html
