# 002 · Develop locally and keep hosting disposable

**Accepted for future deployment**

Start on Ubuntu under WSL2. When public hosting is needed, target a DigitalOcean General Purpose Droplet with 4 dedicated vCPUs and 16 GiB RAM. Predictable CPU availability matters during simultaneous interactive lessons. The dedicated plan avoids tracking Lightsail burst capacity at a higher base cost.

Keep live Shiny state in each session. A lost VM ends active experiments. Plan for downloadable recipes so learners can preserve work themselves. Avoid a database and routine VM backups while no unique durable data lives on the host.

Before launch, rebuild on a clean VM using the versioned image and deployment configuration, restore external configuration and verify both lessons. Revisit backups before accepting data that users expect to persist. Measure concurrency before promising classroom capacity.

See [infrastructure](../architecture/infrastructure.md) for sizing, costs and recovery.
