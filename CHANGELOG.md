# Changelog

All notable changes to the dlake Helm Charts repository are documented here.

## [Unreleased]

### Breaking
- **wazuh** version bump `2.8.1` → `3.0.0`; run Wazuh 5.0.0 (indexer, dashboard, manager, agent). A 4.x release cannot be upgraded in place: the chart refuses to render over one, and its volumes have new names, so install it next to the old release or after removing it (chart README, "Migrating from chart 2.x"). One `credentials` block replaces `indexer.cred`, `dashboard.cred`, `wazuh.apiCred` and `wazuh.key`, and generates what is left empty; Argo CD needs `credentials.existingSecret` and `wazuh.authd.existingSecret`. Agents use the official `wazuh/wazuh-agent` image. Values without a counterpart in 5.0 (syslog listener, SMTP alerts, local rules and decoders) stop the render and name the replacement
- **pingvin-share** version bump `1.8.0` → `2.0.0`; appVersion `v1.6.1` → `v2.1.1` (the previous default tag is not published for `smp46/pingvin-share-x`); remove unused nginx emptyDir volumes (no chart ships nginx, so nginx2root needs no image change); CI values use chart-default data paths so `ct install` works under `readOnlyRootFilesystem`
- **cryptgeon** version bump `2.11.0` → `3.0.0`; requires cryptgeon v3: cache URL passed as `CACHE` instead of `REDIS`, liveness probe `/api/live/` → `/`, readiness probe `/` → `/healthz`, appVersion `2.8.2` → `3.0.0-rc.4`; v2 notes are not readable by v3

### Added
- **ocsinventory** version bump `1.3.4` → `1.4.0`; add Gateway API HTTPRoute support + HTTP→HTTPS redirect (port of the bookstack 2.6.0 pattern) — new `templates/httproute.yaml` and `templates/httproute-redirect.yaml`, new `httpRoute.*` values (incl. `httpsRedirect`), `values.schema.json` block with `statusCode` enum; backendRef targets the `<fullname>` Service on port 80; loop-safe guards and skip+warn semantics identical to the other charts; `ingress.basicauth` is Ingress-only (NOTES warning when combined with `httpRoute.enabled`); `ingress.*` unchanged (still enabled by default), both toggle independently
- **wazuh** version bump `2.7.4` → `2.8.0`; add Gateway API support for the dashboard — new `dashboard.httpRoute.*` values and `templates/dashboard/httproute.yaml` create an `HTTPRoute` `<fullname>-dashboard` (`gateway.networking.k8s.io/v1`) attaching to a pre-existing Gateway via `parentRefs`; `templates/dashboard/httproute-redirect.yaml` adds the HTTP→HTTPS redirect route `<fullname>-dashboard-http-redirect` (on by default, loop-safe guards, skipped with a NOTES warning when no HTTP listener is named — same semantics as bookstack/cryptgeon/pingvin-share); when `dashboard.enable_ssl: true`, new `templates/dashboard/backendtlspolicy.yaml` renders a `BackendTLSPolicy` (`gateway.networking.k8s.io/v1`, Gateway API ≥ v1.4) with CA from `backendTLSPolicy.caCertificateRefs` or `wellKnownCACertificates: System` (rendering fails until one is set) and the chart adds `dnsNames` to the dashboard Certificate (reissues `dashboard-tls`, rolls the dashboard once); `dashboard.sso.oidc.baseRedirectUrl` / `dashboard.sso.saml.kibanaUrl` default to `httpRoute.hostnames[0]` when only the HTTPRoute is enabled; `values.schema.json` gains `dashboard.httpRoute` with `statusCode` and `wellKnownCACertificates` enums; defaults render unchanged
- **bookstack** version bump `2.7.0` → `2.8.0`; add `modules` value — released theme module ZIPs (`url` + required `sha256`, optional `enabled`) are downloaded by a new `install-modules` init container (same image as BookStack), checksum-verified, extracted into an `emptyDir` and mounted read-only at `themes/helm-hacks/modules/<name>/`, for modules too large for the 1 MiB hacks ConfigMap; `APP_THEME=helm-hacks` is set when hacks or modules are used; module names colliding with `hacks` keys fail rendering; hacks are now mounted per module folder (`subPath`) at unchanged paths; pods need HTTPS egress to the download host (with `networkPolicy.enabled` add an `egress.extraRules` entry); new `ci/modules-values.yaml` installs File Attachment Preview v1.3.0 next to a hack
- **bookstack** version bump `2.6.0` → `2.7.0`; add `hacks` value — each entry is rendered into ConfigMap `<fullname>-hacks` and mounted read-only as a BookStack theme system module under `themes/helm-hacks/modules/<name>/`, with `APP_THEME=helm-hacks` set automatically and `bookstack-module.json` generated (content-hashed version); hack file changes roll the Deployment via `checksum/hacks`; bump `appVersion` `25.12` → `26.9` (theme modules require BookStack v26.03+); new `ci/hacks-values.yaml` installs the WYSIWYG Docx Import hack
- **bookstack** version bump `2.5.2` → `2.6.0`; add Gateway API HTTPRoute support + HTTP→HTTPS redirect (port of the cryptgeon 2.11.0 / pingvin-share 1.8.0 pattern) — new `templates/httproute.yaml` and `templates/httproute-redirect.yaml`, new `httpRoute.*` values (incl. `httpsRedirect`, helm-docs `# --` style), `values.schema.json` block with `statusCode` enum; loop-safe guards and skip+warn semantics identical to the other charts; documented caveat + NOTES warning that `networkPolicy.enabled` drops Cilium Gateway traffic (plain NP selectors cannot match the `ingress` entity — use CiliumNetworkPolicy `fromEntities: [ingress]` or disable NP); `ingress.*` unchanged, both toggle independently
- **cryptgeon** version bump `2.10.0` → `2.11.0`; add Gateway API HTTPRoute support + HTTP→HTTPS redirect (port of the pingvin-share 1.8.0 pattern) — new `templates/httproute.yaml` and `templates/httproute-redirect.yaml`, new `httpRoute.*` values (incl. `httpsRedirect`), `values.schema.json` block with `statusCode` enum; HTTPRoute references a pre-existing Gateway via `parentRefs`, redirect is a secondary `<fullname>-http-redirect` route on the HTTP listener (on by default, loop-safe, skip+warn when no HTTP listener named); `ingress.*` unchanged, both toggle independently
- **pingvin-share** version bump `1.7.0` → `1.8.0`; add HTTP→HTTPS redirect for Gateway API — new `httpRoute.httpsRedirect.*` values and `templates/httproute-redirect.yaml` render a secondary HTTPRoute `<fullname>-http-redirect` on the Gateway's HTTP (`:80`) listener with a `RequestRedirect` filter (`scheme: https`, `statusCode` default 301); on by default, scoped under `httpRoute.enabled`; reuses the app `parentRefs` with `httpsRedirect.sectionName` swapped for the HTTP listener; template `fail`s if the app route has no `sectionName` or if the redirect and app listeners collide (HTTPS→HTTPS loop); skipped with a NOTES warning when no HTTP listener is named
- **pingvin-share** version bump `1.6.3` → `1.7.0`; add Gateway API support — new `httpRoute.*` values and `templates/httproute.yaml` create an `HTTPRoute` (`gateway.networking.k8s.io/v1`) attaching to a pre-existing Gateway via `parentRefs` (chart does not create the Gateway; TLS stays on the Gateway listener); `ingress.*` unchanged, `ingress.enabled` and `httpRoute.enabled` toggle independently; template `fail`s if `httpRoute.enabled` and a `parentRefs[].name` is empty (would render a CRD-invalid route that still passes `helm lint`)

### Fixed
- Release workflow passes cosign a valid reference — `helm push` prints `Pushed: ghcr.io/…` without the `oci://` the script expected, so the `Pushed:` label stayed in the reference and signing failed (`could not parse reference`); `pingvin-share-2.0.0` was published unsigned because of it
- Release workflow pushes OCI charts to `oci://ghcr.io/dlake-io/charts` — the repository owner `DLAKE-IO` was used verbatim, which OCI rejects (`invalid reference: invalid repository`), so every release run failed at the GHCR push and no chart was ever published to GHCR, signed with cosign, or README-regenerated; chart-releaser now runs with `skip_existing: true`, so re-running a release after a partial failure no longer fails on the already-created GitHub release (`wazuh-2.8.1` was added to `index.yaml` manually from its existing release asset after such a failure)
- **ocsinventory** `1.4.0`; NOTES.txt no longer fails rendering with `ingress.enabled: false` (it read the undefined `service.type`, so `helm lint`/`ct lint` with `ci/mariadb-values.yaml` failed) — the fallback prints `kubectl port-forward svc/<fullname> 8080:80`, and Ingress URLs print host and path instead of the raw `hosts` map; the app image falls back to the chart `appVersion` when `image.tag` is empty (previously rendered the invalid reference `ocsinventory/ocsinventory-docker-image:`); `values.yaml` passes the repo yamllint config (comment spacing, `metrics` indentation; no value changes)
- **bookstack** `2.8.0`; CI values (`ci/hacks-values.yaml`, `ci/mariadb-values.yaml`, `ci/modules-values.yaml`) use a valid 32-byte `app.key` — the previous key decoded to 37 bytes, which Laravel's AES-256-CBC encrypter rejects, so BookStack answered 500 on `/status` and `ct install` readiness could not pass
- **bookstack** version bump `2.6.0` → `2.7.0`; README is now generated by helm-docs again — `README.md.gotmpl` uses `chart.homepageLine` (helm-docs 1.14.2 has no `chart.homepageSection`, which truncated the README); value comments fixed so the generated table keeps the `app.key` description (a ` --show` sequence was parsed as a helm-docs key separator), escapes `\|` in `oidc.displayNameClaims`, and states that `valkey.enabled` sets both `SESSION_DRIVER` and `CACHE_DRIVER`
- **ocsinventory** version bump `1.3.3` → `1.3.4`; `README.md.gotmpl` uses `chart.homepageLine` instead of the undefined `chart.homepageSection`, so helm-docs 1.14.2 renders the full README instead of truncating it
- **wazuh** version bump `2.7.3` → `2.7.4`; `README.md.gotmpl` uses `chart.homepageLine` instead of the undefined `chart.homepageSection`; the hand-written README sections (PVC ownership fix, audit webhook listener, SMTP notifications, custom rules) moved into the template so helm-docs keeps them; the README now also carries the generated Maintainers, Source Code, Requirements and Values sections
- **pingvin-share** version bump `1.6.2` → `1.6.3`; add `caddy-config` (`/.config`) and `caddy-data` (`/.local`) emptyDir volumes — fixes Caddy errors when `readOnlyRootFilesystem: true` is set (Caddy needs writable dirs for config autosave and TLS storage locks)

### Changed
- **wazuh** version bump `2.8.0` → `2.8.1`; bump indexer, dashboard and manager image tags `4.14.7` → `4.14.9` (the manager tag also drives the webhook listener sidecars); bump `appVersion` to `4.14.9`; pin `agent.images.tag` to `4.14.1` — `kinseii/wazuh-agent` publishes no `4.14.7` or `4.14.9` tag, so the default `agent.enabled: true` install can pull its image again
- **wazuh** version bump `2.7.2` → `2.7.3`; bump all component image tags `4.14.5` → `4.14.7` (indexer, dashboard, manager, agent); bump `appVersion` to `4.14.7`
- **wazuh** version bump `2.7.1` → `2.7.2`; bump all component image tags `4.14.4` → `4.14.5` (indexer, dashboard, manager, agent)

### Fixed
- **wazuh** version bump `2.7.0` → `2.7.1`; add `matchPattern: "*"` DNS proxy rule to both DNS egress entries (`kube-dns` and `coredns`) in the shared `wazuh.ciliumNetworkPolicy.dnsEgress` helper — without this rule Cilium's DNS proxy intercepts port-53 traffic but drops all FQDN responses (policy-mode `dnsProxy` rejects queries with no matching `rules.dns` entry); all four CNPs (master, worker, indexer, dashboard) inherit the fix

### Added
- **wazuh** version bump `2.6.0` → `2.7.0`; add `wazuh.emailNotification.*` values block; parameterize SMTP/email settings in `_ossec_conf.tpl` primary `<global>` block — fixes `wazuh-maild` not starting when email config was injected via `extraConf` second `<global>` (startup script reads first `<email_notification>` only; analysisd reads all blocks — split-brain caused `mail:true` in alerts with no emails delivered)
- **wazuh** version bump `2.5.2` → `2.6.0`; wire `wazuh.localRules` values key to the manager ConfigMap — operators can now inject custom rules via values instead of forking the chart; fixes broken stub that called a non-existent helper template

### Fixed
- **wazuh** version bump `2.5.1` → `2.5.2`; add `fix-permissions` initContainer (alpine:3, chown 999:999) and `fsGroupChangePolicy: OnRootMismatch` to master and worker StatefulSets; correct `fsGroup` from hardcoded `101` to `999` (actual wazuh GID in 4.x images) — fixes stale `root:root` ownership on PVC subPath dirs that caused `wazuh-db: ERROR: Couldn't create SQLite database 'queue/db/global.db'` after pod restarts; add helm template smoke test to CI for wazuh chart (previously excluded from `ct lint`)
- **wazuh** version bump `2.3.2` → `2.3.3`; fix master/worker NetworkPolicy and CiliumNetworkPolicy: when `wazuh.loadBalancer.enabled=true`, all four policies now allow all LB-exposed ports (TCP 1515, 55000, 1514, 514 + UDP 514) from the configured `sourceCIDRs` (or `fromEntities: cluster` / open rule when unset) — the LB Service selector targets both master and worker pods, so both must accept all LB ports to prevent random connection drops
- **wazuh** version bump `2.3.1` → `2.3.2`; fix worker CiliumNetworkPolicy: use `fromCIDR` when `loadBalancer.sourceCIDRs` is set, fall back to `fromEntities: [cluster]` otherwise (combining both is unsupported by Cilium)

### Changed
- **wazuh** version bump `2.3.0` → `2.3.1`; bump all component image tags `4.14.3` → `4.14.4`

### Fixed
- **wazuh** version bump `2.5.0` → `2.5.1`; inject webhook listener sidecar into worker pods (alongside master); add `webhook-https` port (443 → 8080) to `wazuh-manager-lb` when `webhookListener.enabled` so external clusters reach any manager pod through the existing LoadBalancer without a second LB; extend NP/CNP webhook ingress rules to worker

### Added
- **wazuh** version bump `2.4.1` → `2.5.0`; added `webhookListener.sourceCIDRs` (list of external K8s API server CIDRs — generates a `fromCIDR` CiliumNetworkPolicy ingress rule so external clusters can reach the webhook sidecar) and `webhookListener.service.loadBalancerSourceRanges` (restricts LB ingress when `type=LoadBalancer`); enables multi-cluster audit log collection with a single Wazuh deployment
- **wazuh** version bump `2.3.3` → `2.4.0`; added `webhookListener` component: a sidecar container injected into the wazuh-master pod that receives Kubernetes API server audit webhook events over HTTPS (port 8080) and forwards them to the Wazuh manager via the analysisd Unix socket at `/var/ossec/queue/sockets/queue`; gated behind `webhookListener.enabled: false`; includes `webhookListener` Service (port 443 → 8080), cert-manager Certificate CR with 4-SAN FQDN, optional audit policy reference ConfigMap, and webhook ingress rules automatically added to the master NetworkPolicy and CiliumNetworkPolicy when both `webhookListener.enabled` and the respective NP/CNP flags are true

### Fixed
- **wazuh** version bump `2.4.0` → `2.4.1`; replace Flask with Python stdlib `http.server` + `ssl` in the webhook listener script (Flask absent from Wazuh image, `ModuleNotFoundError` on start); add `PYTHONUNBUFFERED=1` env var to sidecar so `kubectl logs` shows output
- **wazuh** version bump `2.3.2` → `2.3.3`; fix master/worker NetworkPolicy and CiliumNetworkPolicy: when `wazuh.loadBalancer.enabled=true`, all four policies now allow all LB-exposed ports (TCP 1515, 55000, 1514, 514 + UDP 514) from the configured `sourceCIDRs` (or `fromEntities: cluster` / open rule when unset) — the LB Service selector targets both master and worker pods, so both must accept all LB ports to prevent random connection drops
- **wazuh** version bump `2.3.1` → `2.3.2`; fix worker CiliumNetworkPolicy: use `fromCIDR` when `loadBalancer.sourceCIDRs` is set, fall back to `fromEntities: [cluster]` otherwise (combining both is unsupported by Cilium)

### Changed
- **wazuh** version bump `2.3.0` → `2.3.1`; bump all component image tags `4.14.3` → `4.14.4`

### Added
- **wazuh** version bump `2.2.0` → `2.3.0`; added `wazuh.loadBalancer.sourceCIDRs` (default `["0.0.0.0/0"]`) for CIDR-scoped LB ingress enforcement — applied to `loadBalancerSourceRanges` on the LB Service, `ipBlock` rules in master/worker NetworkPolicy, and `fromCIDR` rules in master/worker CiliumNetworkPolicy; worker ingress is narrowed to configured CIDRs plus same-namespace pods when LB is enabled
- **wazuh** version bump `2.1.0` → `2.2.0`; added `CiliumNetworkPolicy` support for all four components (dashboard, indexer, manager-master, manager-worker); each component has an independent `ciliumNetworkPolicy.enabled` flag (default `false`, coexists with existing `networkPolicy`); DNS egress (UDP+TCP/53 to kube-dns and coredns) via shared `wazuh.ciliumNetworkPolicy.dnsEgress` named template; syslog ports (514 TCP/UDP) in worker CNP gated on `wazuh.syslog_enable`; CTI egress via `toEntities: ["world"]` in master and worker CNPs; `externalIndexer` guard added to existing NetworkPolicy templates (dashboard, master, worker)
- **wazuh** version bump `2.0.0` → `2.1.0`; ported upstream fixes from morgoved/wazuh-helm (5 commits evaluated through 2026-03-24, 4 applied — 1 already present in clyso-dr refactoring)
- **wazuh** version `2.0.0`; new chart deploying Wazuh XDR/SIEM platform (manager, indexer, dashboard, agent DaemonSet); sourced from clyso-dr/wazuh-helm

### Fixed
- **bookstack** version bump `2.5.1` → `2.5.2`; set `valkey.architecture: standalone` to prevent the Bitnami Valkey subchart from defaulting to `replication` mode (which deploys an unneeded primary + 3-replica cluster)

### Added
- **bookstack** `valkey.auth.password` value; inline Valkey password passed to the Bitnami subchart

### Changed
- **bookstack** version bump `2.4.1` → `2.5.1`; when `valkey.auth.enabled: true`, `VALKEY_PASSWORD` is now injected via `secretKeyRef` from the referenced Secret and `REDIS_SERVERS` is composed as `host:port:db:$(VALKEY_PASSWORD)` — Kubernetes expands the variable at container start time, delivering the correct four-part connection string BookStack requires, without relying on Helm `lookup()`
- **bookstack** `valkey.auth.existingSecret` and `valkey.auth.existingSecretPasswordKey` values; `REDIS_PASSWORD` is now injected from the referenced Secret when `valkey.auth.enabled` is true
- **bookstack** `externalValkey.auth.existingSecret` and `externalValkey.auth.existingSecretPasswordKey` values for authenticated external Valkey/Redis
- **bookstack** Valkey subchart dependency (`oci://registry-1.docker.io/bitnamicharts/valkey ^5.4.3`) for centralized PHP session and cache storage; enables horizontal scaling with multiple replicas
- **bookstack** `externalValkey` values block for connecting to an existing Redis-compatible service instead of the bundled subchart
- **bookstack** `bookstack.valkey.fullname`, `bookstack.redisServers`, and `bookstack.redis.enabled` template helpers in `_helpers.tpl`
- **bookstack** NetworkPolicy egress rule for Valkey port 6379 when `valkey.enabled`
- `values.schema.json` for all four charts (bookstack, cryptgeon, ocsinventory, pingvin-share)
- `ci/` test values directories for all charts — enables reliable `ct install` testing
- `README.md.gotmpl` templates for bookstack, cryptgeon, and ocsinventory
- `scripts/update-readme.py` — auto-updates root README charts table on release
- Artifact Hub annotations (`artifacthub.io/category`, `artifacthub.io/prerelease`) in all `Chart.yaml` files
- Maintainers block in `cryptgeon` and `pingvin-share` Chart.yaml
- helm-docs binary caching in CI workflow (faster PR validation)
- `restartPolicy: Never` on ocsinventory Helm test pod

### Changed
- **bookstack** version bump `2.4.0` → `2.4.1`; patch bump for CI/CD pipeline testing
- **bookstack** version bump `2.3.0` → `2.4.0`; authenticated Valkey support via `REDIS_PASSWORD` injected from a Kubernetes Secret
- **bookstack** version bump `2.2.1` → `2.3.0`; `SESSION_DRIVER` and `CACHE_DRIVER` automatically set to `redis` when Valkey is configured; `storage-framework-cache` and `storage-framework-sessions` emptyDir mounts are now chart-managed and omitted when Valkey is active; MariaDB subchart migrated to OCI registry (`oci://registry-1.docker.io/bitnamicharts`) and version bumped `20.x.x` → `23.x.x`
- **bookstack** version bump `2.2.0` → `2.2.1`; appVersion bumped `25.11` → `25.12`
- **bookstack** version bump `2.1.1` → `2.2.0`; hardened pod security (`readOnlyRootFilesystem: true`, `seccompProfile: RuntimeDefault`, `runAsGroup`); added `extraVolumeMounts`/`extraVolumes` Deployment support with seven emptyDir mounts for all runtime-writable paths
- **bookstack** version bump `2.1.0` → `2.1.1`
- **cryptgeon** version bump `2.9.0` → `2.10.0`; migrated from Bitnami Redis `20.x.x` (HTTPS repo) to Bitnami Valkey `5.x.x` (OCI registry); `redis.*` / `externalRedis.*` values renamed to `valkey.*` / `externalValkey.*` (**breaking**)
- **cryptgeon** version bump `2.8.2` → `2.9.0`; Redis subchart upgraded `17.x.x` → `20.x.x`
- **ocsinventory** version bump `1.3.2` → `1.3.3`; `image.tag` fixed to `""` (was `"2.12.1"` mismatched with appVersion `2.12.3`); metrics exporter updated from `debian-11` to `debian-12`
- **pingvin-share** version bump `1.6.1` → `1.6.2`
- `validate-chart-schema` enabled in `ct.yaml` (was disabled)
- Git identity in release workflow changed to `github-actions[bot]` (was `helm-bot`)
- GHCR push/sign steps refactored — digest captured from initial push, eliminating duplicate push
- Busybox image in cryptgeon and pingvin-share test pods pinned to `busybox:1.37.0`
- curlimages/curl in ocsinventory test pod pinned to `curlimages/curl:8.11.0`
- Root `README.md` restructured with proper intro, navigation, and auto-update markers
- `dependabot.yml` updated with action grouping and Renovate recommendation for Helm deps

### Removed
- Deprecated workflows directory `.github/workflows/deprecated/`
- `CHANGELOG.md` placeholder (replaced with this file)

---

## wazuh

### [3.0.0] — 2026-12-24
- **Breaking:** run Wazuh 5.0.0; `appVersion` `4.14.9` → `5.0.0`. Wazuh cannot upgrade a 4.x deployment in place: rendering fails when the namespace holds one, and the volume claims are now named `data-<pod>`, so a new installation never opens 4.x data. The chart README describes the migration and lists every changed value
- **Breaking:** `credentials` replaces `indexer.cred`, `dashboard.cred`, `wazuh.apiCred` and `wazuh.key`. Empty passwords are generated once, stored in the Secret `<fullname>-credentials` and kept after an uninstall. With `helm template` (Argo CD), set `credentials.existingSecret` and `wazuh.authd.existingSecret`
- **Breaking:** the agent DaemonSet runs `wazuh/wazuh-agent`, enrolls with the password in `wazuh.authd` (at least 16 characters, generated when empty) after verifying the manager, and keeps its identity in `agent.hostDataPath` (`/var/lib/wazuh`) on the node. `agent.joinManager` now takes `managerHost`, `port`, `caSecret` and `tlsVerification`; `agent.enrollmentTokenSecret` enrolls with a token instead
- **Breaking:** agents connect to the new Service `<fullname>-manager-agents` (`wazuh.agentService`), on 1517 for 5.x agents and on 1514 and 1515 for 4.x ones; `wazuh.config.remote.legacy.enabled: false` closes the last two. `wazuh.worker.service` is gone, `wazuh.master.service` only serves the API, and the load balancer no longer carries it
- **Breaking:** `filebeat-tls` is replaced by `remoted-tls` and `apid-tls`; with `certificates.enabled: false` both have to exist. An external indexer needs `externalIndexer.caSecret`
- **Removed:** `wazuh.syslog_enable`, `wazuh.emailNotification`, `wazuh.localRules`, `wazuh.localDecoder`, `wazuh.internalOptions`, `wazuh.env`, `wazuh.initContainer`, `wazuh.fixPermissions`, `wazuh.*.fsGroupChangePolicy`, `wazuh.*.conf`, `indexer.config`, `indexer.ldap.roleMappings.manageWazuhIndex`, `dashboard.sso.oidc.primary`, `dashboard.sso.saml.primary`, `agent.apiCred`, `agent.service`. Setting one of them fails with the replacement
- Added: `wazuh.config` writes any option of `wazuh-manager.conf` from YAML; `certificates.agentListener` adds names and addresses to the certificate agents verify; every component has a startup probe
- Changed: the indexer verifies the host names of its nodes, may reach port 443 for threat intelligence, and defaults to a 2 GB heap (2Gi requested, 4Gi limit); the managers default to 1 CPU and 1Gi requested, with 2 CPU and 2Gi as the limit
- Changed: all certificates come from one issuer. With `certificates.issuer.name`, the chart no longer creates its own CA, and the issuer has to sign with a self-signed root CA
- Changed: the audit webhook listener sends one event per line to the engine, as the `kubernetes` integration of Wazuh 5.0 expects. Enable that integration in the dashboard
- Changed: the upgrade Job only loads the authentication settings and the role mappings, so internal users and roles created in the dashboard survive an upgrade
- Fixed: worker anti-affinity never matched a pod; `agent.podAnnotations` and `indexer.additionalConfigs` templates did not work; the manager got `https://https://…` for an external indexer; the API Service was called `wazuh` in every release; `wazuh.enabled: false` still deployed the managers
- Fixed: `helm upgrade` restarted pods again after a `kubectl rollout restart`. The pods now also name their main container, so `kubectl logs` and `kubectl exec` work without `-c`
- Fixed: enabling OIDC or SAML with the default values made the indexer refuse every password, including the ones of the dashboard and the managers, and enabling both dropped one of them. SAML now comes last (`dashboard.sso.saml.order` `1` → `10`), and orders that cannot work fail the render. The default `dashboard.sso.oidc.baseRedirectUrl` lacked `https://`

### [2.8.1] — 2026-11-04
- Changed: bump indexer, dashboard and manager image tags `4.14.7` → `4.14.9`; bump `appVersion` to `4.14.9`. Upstream 4.14.8 and 4.14.9 are fix and hardening releases; no configuration changes are required
- Fixed: `agent.images.tag` defaults to `4.14.1`, the newest tag `kinseii/wazuh-agent` publishes on Docker Hub; the previous default `4.14.7` did not exist, so the agent DaemonSet could not pull its image. Agents older than the manager are supported; override `agent.images.tag` to pin a different tag

### [2.8.0] — 2026-11-04
- Added `dashboard.httpRoute.*`: Gateway API `HTTPRoute` `<fullname>-dashboard` to the dashboard Service, attached to a pre-existing Gateway via `parentRefs` (`name` required); `dashboard.ingress` and `dashboard.httpRoute` toggle independently
- Added HTTP→HTTPS redirect route `<fullname>-dashboard-http-redirect` (`dashboard.httpRoute.httpsRedirect.*`, status 301 by default) on the Gateway's HTTP listener; rendering fails if the app route has no `sectionName` or both routes share a listener; skipped with a NOTES warning when no HTTP listener is named
- Added `BackendTLSPolicy` `<fullname>-dashboard` (`dashboard.httpRoute.backendTLSPolicy.*`) when `dashboard.enable_ssl: true`, so the Gateway connects to the HTTPS dashboard; requires Gateway API ≥ v1.4 CRDs and exactly one of `caCertificateRefs` (ConfigMap with key `ca.crt`) or `wellKnownCACertificates: System`
- With the policy active and `certificates.enabled: true`, the dashboard Certificate gains `dnsNames` (`<fullname>-dashboard`, `<fullname>-dashboard.<namespace>.svc`, `backendTLSPolicy.hostname`); cert-manager reissues `dashboard-tls` and the dashboard rolls once. Own `dashboard-tls` Secrets must carry a SAN matching `backendTLSPolicy.hostname`
- Changed: `dashboard.sso.oidc.baseRedirectUrl` and `dashboard.sso.saml.kibanaUrl` default to `dashboard.httpRoute.hostnames[0]` when the HTTPRoute is enabled and the Ingress is not; otherwise still `dashboard.ingress.host`
- Install NOTES show the Gateway hostname(s), redirect status and backend TLS status

### [2.7.4] — 2026-10-16
- Fixed: `README.md.gotmpl` used `chart.homepageSection`, which helm-docs 1.14.2 does not define (rendering aborted and truncated the README); switched to `chart.homepageLine`
- Moved the hand-written README sections (PVC ownership fix, Kubernetes audit webhook listener, email/SMTP notifications, custom rules) into `README.md.gotmpl`; README regenerated by helm-docs and now includes Maintainers, Source Code, Requirements and the Values table

### [2.7.3] — 2026-08-19
- Changed: bump all component image tags `4.14.5` → `4.14.7` (indexer, dashboard, manager, agent); bump `appVersion` to `4.14.7`
- Note: the agent image `kinseii/wazuh-agent` publishes only `latest` and `4.14.1` upstream — tag `4.14.7` does not exist on Docker Hub, so `agent.enabled: true` deployments must override `agent.images.repository`/`agent.images.tag` with a reachable image

### [2.7.2] — 2026-05-28
- Changed: bump all component image tags `4.14.4` → `4.14.5`; bump `appVersion` to `4.14.5`

### [2.7.1] — 2026-05-28
- Fixed: add `matchPattern: "*"` DNS proxy rule to both `kube-dns` and `coredns` egress entries in the shared `wazuh.ciliumNetworkPolicy.dnsEgress` helper; without this rule Cilium's DNS proxy intercepts port-53 traffic but rejects all FQDN responses (no matching `rules.dns` policy entry), breaking DNS resolution for all four CNP-enabled components

### [2.7.0] — 2026-05-27
- Added: `wazuh.emailNotification.*` values block (`enabled`, `smtpServer`, `emailFrom`, `emailTo[]`, `maxPerHour`, `logSource`, `alertLevel`); replaced hardcoded SMTP lines in `_ossec_conf.tpl` `<global>` block with template values
- Fixed: `wazuh-maild` not starting when email config was supplied via `extraConf` second `<global>` block — `wazuh-control` startup script reads only the first `<email_notification>` tag; `analysisd` reads all blocks; the mismatch caused `mail:true` in `alerts.json` with zero emails delivered; setting values in the primary `<global>` block fixes both paths

### [2.6.0] — 2026-05-27
- Added: wire `wazuh.localRules` values key to manager ConfigMap (`configmap.yaml`); operators can now override `local_rules.xml` via values — set `wazuh.localRules` to any XML string to inject custom rules without forking the chart
- Fixed: `wazuh.localRules` default in `values.yaml` was a broken stub calling a non-existent helper template (`wazuh.localRules`); replaced with valid empty `<group>` XML

### [2.5.2] — 2026-04-27
- Fixed: add `fix-permissions` initContainer (alpine:3, `runAsUser: 0`) to master and worker StatefulSets; mounts full PVC at `/data`, runs `mkdir -p /data/wazuh && chown -R 999:999 /data/wazuh && chmod -R u+rwX,g+rwX /data/wazuh` before any Wazuh process starts — eliminates `wazuh-db: ERROR: Couldn't create SQLite database 'queue/db/global.db'` caused by kubelet creating subPath dirs as `root:root`
- Fixed: correct `fsGroup` in pod securityContext from hardcoded `101` to `wazuh.fixPermissions.gid` (default `999`); the previous value `101` did not match the actual wazuh process GID (999 in Wazuh 4.x images) and caused kubelet to apply the wrong group to mount points
- Fixed: add `fsGroupChangePolicy: OnRootMismatch` to master and worker pod securityContext (K8s 1.20+; suppress via `wazuh.master.fsGroupChangePolicy: ""` / `wazuh.worker.fsGroupChangePolicy: ""`); acts as belt-and-suspenders against ownership drift on new files
- Added: `wazuh.fixPermissions.{enabled,image,uid,gid}` values (defaults: `true`, `alpine:3`, `999`, `999`) — uid/gid control both the initContainer chown target and the pod securityContext fsGroup; verify with `kubectl exec wazuh-manager-master-0 -- id wazuh`
- Added: helm template smoke test in CI for wazuh chart (chart was previously excluded from `ct lint`; `helm template` now validates template renders correctly on every PR that touches wazuh)

### [2.5.1] — 2026-04-27
- Fixed: inject webhook listener sidecar into worker pods; add `webhook-https` port (443 → 8080) to `wazuh-manager-lb` when `webhookListener.enabled`; extend NP/CNP webhook ingress rules to cover worker pods — external clusters now hit any manager pod through the existing LoadBalancer

### [2.5.0] — 2026-04-27
- Added `webhookListener.sourceCIDRs`: list external K8s API server CIDRs to add a `fromCIDR` CiliumNetworkPolicy ingress rule — enables multi-cluster audit webhook collection
- Added `webhookListener.service.loadBalancerSourceRanges`: restrict LoadBalancer ingress to specified CIDRs when `webhookListener.service.type=LoadBalancer`

### [2.4.1] — 2026-04-27
- Fixed webhook listener sidecar: replaced Flask with Python stdlib `http.server` + `ssl` — Flask is absent from the Wazuh manager image, causing `ModuleNotFoundError` on start; zero external dependencies now required
- Fixed webhook listener sidecar: added `PYTHONUNBUFFERED=1` env var — without it Python buffers stdout and `kubectl logs` shows no output

### [2.4.0] — 2026-04-25
- Added `webhookListener` sidecar component: receives Kubernetes API server audit webhook events over HTTPS and forwards to the Wazuh manager via Unix socket; gated by `webhookListener.enabled: false`
- New values: `webhookListener.service.{port,containerPort,type,annotations}`, `webhookListener.tls.existingSecret`, `webhookListener.auditPolicy.enabled`, `webhookListener.{resources,livenessProbe,readinessProbe,extraEnvVars,podAnnotations}`
- New templates: `templates/webhook-listener/configmap-script.yaml`, `certificate.yaml`, `service.yaml`, `configmap-audit-policy.yaml`
- Modified: `templates/manager/master/statefulset.yaml` (sidecar + volumes); `templates/manager/master/networkpolicy.yaml` (webhook ingress when `webhookListener.enabled`); `templates/manager/master/ciliumnetworkpolicy.yaml` (webhook ingress from `host`/`remote-node` entities)

### [2.3.2] — 2026-04-23
- Fixed worker CiliumNetworkPolicy: mutually exclusive `fromCIDR` (when `loadBalancer.sourceCIDRs` is set) vs `fromEntities: [cluster]` (otherwise) — combining both is unsupported by Cilium

### [2.3.1] — 2026-04-23
- Bumped all component image tags from `4.14.3` to `4.14.4`

### [2.3.0] — 2026-04-23
- Added `wazuh.loadBalancer.sourceCIDRs` (default `["0.0.0.0/0"]`): CIDR list applied to `loadBalancerSourceRanges` on the LB Service, `ipBlock` ingress rules in master and worker NetworkPolicy, and `fromCIDR` ingress rules in master and worker CiliumNetworkPolicy; worker port ingress narrows to configured CIDRs plus same-namespace pods when LB is enabled

### [2.2.0] — 2026-04-23
- Added CiliumNetworkPolicy support for all four components (dashboard, indexer, manager-master, manager-worker) with independent `ciliumNetworkPolicy.enabled` flags

### [2.1.0] — 2026-04-17
- Applied upstream fixes from morgoved/wazuh-helm (commits c3ccd85 through 090a902b / wazuh-1.0.22)
- Added null-checks for `global.dualStack` in all 7 service.yaml files (prevents nil-pointer panic when `global.dualStack` is omitted from user values overrides)
- Added `apiVersion: v1` / `kind: PersistentVolumeClaim` to all 3 volumeClaimTemplates (fixes ArgoCD SSA perpetual diff)
- Added optional resource constraints to indexer init job (`indexer.job.resources`)
- Added NFS-backed snapshot storage for OpenSearch backups (`indexer.snapshot.*`) — new PVC, volume mount, and `path.repo` in opensearch.yml config
- Added `charts/wazuh/UPSTREAM.md` tracking fork lineage and sync log

### [2.0.0] — 2026-04-17
- Initial chart: Wazuh 4.14.3 XDR/SIEM platform (manager master + workers, OpenSearch indexer, dashboard, agent DaemonSet)
- Sourced from [clyso-dr/wazuh-helm](https://github.com/clyso-dr/wazuh-helm), originally [morgoved/wazuh-helm](https://github.com/morgoved/wazuh-helm)
- cert-manager subchart dependency (condition: `cert-manager.enabled`)
- ARM architecture support via nodeSelector
- cert-manager integration for TLS certificate management

---

## bookstack

### [2.8.0] — 2026-10-22
- Added `modules` value: install released BookStack theme modules from a ZIP URL (`url`, required `sha256`, optional `enabled`), e.g. [File Attachment Preview](https://github.com/pronomix-gmbh/bookstack_file_attachment_preview), which is too large for the 1 MiB hacks ConfigMap
- New init container `install-modules` (same image as BookStack) downloads each ZIP on every pod start, verifies the SHA-256 and extracts it; a download or checksum failure keeps the pod in `Init:Error` with the reason in `kubectl logs <pod> -c install-modules`
- Pods need HTTPS egress to the module download host; with `networkPolicy.enabled: true` add an `ipBlock` rule via `networkPolicy.egress.extraRules`
- `APP_THEME=helm-hacks` is now set when either `hacks` or `modules` is used; module names must not match `hacks` keys
- Hacks are now mounted per module folder via `subPath` (container paths unchanged); hack changes still roll the Deployment via `checksum/hacks`
- Fixed CI values `app.key` (was 37 bytes, AES-256-CBC needs 32), so `ct install` pods pass readiness; chart defaults unchanged

### [2.7.0] — 2026-10-16
- Added `hacks` value: install any [BookStack hack](https://www.bookstackapp.com/hacks/) (Head HTML, Visual or Logical Theme System) from values alone; each entry (`files`, optional `description`, optional `enabled`) becomes a theme system module mounted read-only at `/var/www/bookstack/themes/helm-hacks/modules/<name>/` from ConfigMap `<fullname>-hacks`
- `APP_THEME=helm-hacks` is set automatically when at least one hack is enabled; do not set `APP_THEME` via `env`/`extraEnv` alongside `hacks`
- `bookstack-module.json` is generated per hack with a content-hashed `version`, so BookStack's head-HTML cache is invalidated when hack files change; supplying it in `files` fails rendering
- Pods roll on hack changes via the `checksum/hacks` pod annotation
- `values.schema.json` validates `hacks` (module folder name pattern, required non-empty `files` map of strings, no unknown keys)
- Bumped `appVersion` `25.12` → `26.9` (default image `solidnerd/bookstack:26.9`); theme system modules require BookStack v26.03+
- Added `ci/hacks-values.yaml` (installs the WYSIWYG Docx Import hack) and a "BookStack hacks" README section with the hack-to-`files` mapping
- README is generated by helm-docs again: `README.md.gotmpl` uses `chart.homepageLine` (helm-docs 1.14.2 has no `chart.homepageSection`); the Values table now follows `values.yaml` comments, with the `app.key` description restored, `\|` escaped in `oidc.displayNameClaims`, and `valkey.enabled` documented as setting both `SESSION_DRIVER` and `CACHE_DRIVER`

### [2.6.0] — 2026-07-13
- Added Gateway API support: new `templates/httproute.yaml` (gated on `httpRoute.enabled`) renders an `HTTPRoute` (`gateway.networking.k8s.io/v1`) attaching to a pre-existing Gateway via `httpRoute.parentRefs`; the chart does not create the Gateway and TLS is terminated at the Gateway listener
- Added HTTP→HTTPS redirect: new `templates/httproute-redirect.yaml` renders a secondary HTTPRoute `<fullname>-http-redirect` on the Gateway's HTTP (`:80`) listener with a `RequestRedirect` filter (`scheme: https`, `statusCode` default 301), reusing the app hostnames; on by default under `httpRoute.enabled`, reuses the app `parentRefs` with `httpsRedirect.sectionName` swapped to the HTTP listener
- Added `httpRoute.*` values (`enabled`, `parentRefs`, `hostnames`, `paths`, `annotations`, `httpsRedirect`) and a `httpRoute` block in `values.schema.json` with `statusCode` constrained to the CRD enum `[301, 302, 303, 307, 308]`; `ingress.*` unchanged and both toggle independently
- Added loop-safety guards: the template `fail`s if the app route omits `parentRefs[].sectionName` or if the redirect and app `sectionName` collide (HTTPS→HTTPS loop); when no HTTP listener is named the redirect is skipped with a NOTES.txt warning
- Added a documented caveat + NOTES.txt warning for `networkPolicy.enabled` with `httpRoute.enabled`: the chart's NetworkPolicy ingress selectors cannot match Cilium's Gateway proxy (`ingress` entity), so Gateway-routed traffic may be silently dropped — use a CiliumNetworkPolicy with `fromEntities: [ingress]` or disable `networkPolicy`
- Ported from the cryptgeon 2.11.0 / pingvin-share 1.8.0 pattern; documented in the chart README "Networking" section

### [2.5.2] — 2026-03-06
- Fixed `valkey.architecture: standalone` not being set; the Bitnami Valkey subchart was defaulting to `replication` architecture and deploying a 4-pod cluster (1 primary + 3 replicas) instead of a single instance

### [2.5.1] — 2026-03-06
- Added `valkey.auth.password` value for inline Valkey password (passed to the Bitnami subchart; stored in the auto-generated `<release>-valkey` Secret)
- When `valkey.auth.enabled: true`, a `VALKEY_PASSWORD` env var is now injected via `secretKeyRef` from the referenced Secret (or the Bitnami auto-generated Secret), and `REDIS_SERVERS` is set to `host:port:db:$(VALKEY_PASSWORD)`. Kubernetes expands the variable at container start time, giving BookStack the full four-part connection string it requires
- Removed the Helm `lookup()`-based chart-managed Secret approach: that approach silently produced an empty password in GitOps environments (ArgoCD, Flux) and clusters with restricted Secret-read RBAC. The `$(VAR_NAME)` substitution mechanism is reliable in all environments
- Removed the incorrect standalone `REDIS_PASSWORD` env var from the bundled Valkey path (BookStack does not read this variable; the password must be the 4th field of `REDIS_SERVERS`)

### [2.4.1] — 2026-03-06
- Patch version bump for CI/CD pipeline testing

### [2.4.0] — 2026-03-06
- Added `valkey.auth.existingSecret` and `valkey.auth.existingSecretPasswordKey` values to the Valkey auth block
- Deployment now injects `REDIS_PASSWORD` from the referenced Kubernetes Secret when `valkey.auth.enabled: true`; falls back to the Bitnami auto-generated Secret (`<release>-valkey`, key: `valkey-password`) when no `existingSecret` is specified
- Added `externalValkey.auth.existingSecret` and `externalValkey.auth.existingSecretPasswordKey` for authenticated external Valkey/Redis connections

### [2.3.0] — 2026-03-05
- Added Valkey subchart dependency (`oci://registry-1.docker.io/bitnamicharts/valkey ^5.x.x`) for centralized PHP session and cache storage
- Added `externalValkey` values block for using an existing Redis-compatible service
- `SESSION_DRIVER` and `CACHE_DRIVER` automatically set to `redis` when `valkey.enabled` or `externalValkey.host` is configured
- `storage-framework-cache` and `storage-framework-sessions` emptyDir mounts are now chart-managed; omitted from the pod spec when Valkey (or externalValkey) is active
- Added `bookstack.valkey.fullname`, `bookstack.redisServers`, and `bookstack.redis.enabled` template helpers
- Added NetworkPolicy egress rule for Valkey port 6379
- Migrated MariaDB subchart from Bitnami Helm repository to OCI registry (`oci://registry-1.docker.io/bitnamicharts`); version bumped `20.x.x` → `23.x.x`

### [2.2.1] — 2026-03-05
- Bumped appVersion `25.11` → `25.12`

### [2.2.0] — 2026-03-05
- Enabled `readOnlyRootFilesystem: true` on the BookStack container
- Added `runAsGroup: 33` and `seccompProfile: RuntimeDefault` to both pod and container security contexts
- Added `extraVolumeMounts` and `extraVolumes` support to the Deployment template
- Mounted seven `emptyDir` volumes for all runtime-writable paths: `/tmp`, `/run`, `bootstrap/cache`, `storage/logs`, `storage/framework/cache`, `storage/framework/sessions`, `storage/framework/views`

### [2.1.1] — 2026-02-26
- Added `values.schema.json` for values validation
- Added Artifact Hub annotations
- Added `ci/mariadb-values.yaml` for install testing
- Added `README.md.gotmpl` template

### [2.1.0] — 2026-02
- Added OIDC authentication support (full configuration with group sync, avatar fetching, RP-initiated logout)
- Added commented OIDC configuration examples in values.yaml

### [2.0.x]
- Added existingSecret support for APP_KEY and database credentials
- Added TLS certificate support for external database connections
- Added LDAP authentication support
- Added NetworkPolicy support
- Added PodDisruptionBudget support
- Added startup probe

---

## cryptgeon

### [3.0.0] — 2026-10-27

**Breaking changes:**
- Requires cryptgeon v3 images; chart 3.x does not work with v2 images — stay on chart 2.x to run cryptgeon v2
- Cache URL is passed as `CACHE` instead of `REDIS` (v3 reads only `CACHE` and otherwise panics at startup with `cannot reach cache`)
- cryptgeon v3 cannot read v2 notes, so existing note links stop working; flush the cache before upgrading — the bundled Valkey is not restarted by `helm upgrade`, so flush it as well as any `externalValkey` instance (see the chart README "Upgrading from 2.x")

**Changes:**
- `appVersion` `2.8.2` → `3.0.0-rc.4`; default image is now `cupcakearmy/cryptgeon:3.0.0-rc.4` (no final `3.0.0` image is published yet)
- Liveness probe `/api/live/` → `/` on the named `http` port; `/` does not touch the cache, so a Valkey outage no longer restarts pods
- Readiness probe `/` → `/healthz`; pods leave the Service while the cache is unreachable (503)
- `cryptgeon.verbosity` / `VERBOSITY` kept; cryptgeon v3 ignores it
- Chart README regenerated: Requirements and Values tables now list the Valkey subchart and `valkey.*` / `externalValkey.*` values instead of the stale `redis.*` rows; new "Upgrading from 2.x" section
- `values.yaml`: replaced tab separators in `cryptgeon.theme_*` with spaces so `ct lint` (yamllint) parses the file; defaults unchanged

### [2.11.0] — 2026-07-08
- Added Gateway API support: new `templates/httproute.yaml` (gated on `httpRoute.enabled`) renders an `HTTPRoute` (`gateway.networking.k8s.io/v1`) attaching to a pre-existing Gateway via `httpRoute.parentRefs`; the chart does not create the Gateway and TLS is terminated at the Gateway listener
- Added HTTP→HTTPS redirect: new `templates/httproute-redirect.yaml` renders a secondary HTTPRoute `<fullname>-http-redirect` on the Gateway's HTTP (`:80`) listener with a `RequestRedirect` filter (`scheme: https`, `statusCode` default 301), reusing the app hostnames; on by default under `httpRoute.enabled`, reuses the app `parentRefs` with `httpsRedirect.sectionName` swapped to the HTTP listener
- Added `httpRoute.*` values (`enabled`, `parentRefs`, `hostnames`, `paths`, `annotations`, `httpsRedirect`) and a `httpRoute` block in `values.schema.json` with `statusCode` constrained to the CRD enum `[301, 302, 303, 307, 308]`; `ingress.*` unchanged and both toggle independently
- Added loop-safety guards: the template `fail`s if the app route omits `parentRefs[].sectionName` or if the redirect and app `sectionName` collide (HTTPS→HTTPS loop); when no HTTP listener is named the redirect is skipped with a NOTES.txt warning
- Ported from the pingvin-share 1.8.0 pattern; documented in the chart README "Networking" section

### [2.10.0] — 2026-03-06

**Breaking changes:**
- `redis.*` values key renamed to `valkey.*` — update your `values.yaml` overrides accordingly
- `externalRedis.*` values key renamed to `externalValkey.*`
- The Bitnami Redis subchart (`https://charts.bitnami.com/bitnami`, `20.x.x`) has been replaced by the Bitnami Valkey subchart (`oci://registry-1.docker.io/bitnamicharts`, `5.x.x`)
- Under the new `valkey` block, `master.persistence` is replaced by `primary.persistence` (Valkey primary/replica naming convention)

**Changes:**
- Migrated cache/store backend from Bitnami Redis to Bitnami Valkey (`oci://registry-1.docker.io/bitnamicharts/valkey ^5.x.x`)
- Added `externalValkey` values block for connecting to an existing Redis-compatible service when `valkey.enabled: false`
- Added `cryptgeon.valkey.fullname` template helper in `_helpers.tpl`
- Internal REDIS URI updated from `redis://<release>-redis-master` to `redis://<release>-valkey-primary`
- Updated `values.schema.json` to validate `valkey` and `externalValkey` keys

### [2.9.0] — 2026-02-26
- Added maintainers block
- Upgraded Redis subchart from `17.x.x` to `20.x.x`
- Added `values.schema.json` for values validation
- Added Artifact Hub annotations
- Added `ci/default-values.yaml` for install testing
- Added `README.md.gotmpl` with TL;DR and installation sections

### [2.8.2]
- Initial chart version tracked in this repository

---

## ocsinventory

### [1.4.0] — 2026-11-04
- Added Gateway API support: new `templates/httproute.yaml` (gated on `httpRoute.enabled`) renders an `HTTPRoute` `<fullname>` (`gateway.networking.k8s.io/v1`) to the `<fullname>` Service on port 80, attaching to a pre-existing Gateway via `httpRoute.parentRefs`; the chart does not create the Gateway and TLS is terminated at the Gateway listener
- Added HTTP→HTTPS redirect: new `templates/httproute-redirect.yaml` renders a secondary HTTPRoute `<fullname>-http-redirect` on the Gateway's HTTP (`:80`) listener with a `RequestRedirect` filter (`scheme: https`, `statusCode` default 301), reusing the app hostnames and parentRefs with `httpsRedirect.sectionName` swapped in; point OCS agents at `https://<host>/ocsinventory` once it is active
- Added `httpRoute.*` values (`enabled`, `parentRefs`, `hostnames`, `paths`, `annotations`, `httpsRedirect`) and a `httpRoute` block in `values.schema.json` with `statusCode` constrained to `[301, 302, 303, 307, 308]`; `ingress.*` unchanged and still enabled by default — set `ingress.enabled: false` for Gateway-only exposure
- Added loop-safety guards: rendering fails if the app route omits `parentRefs[].sectionName` or if the redirect and app `sectionName` collide; when no HTTP listener is named the redirect is skipped with a NOTES.txt warning
- `ingress.basicauth` is enforced only on the Ingress (ingress-nginx annotations); the HTTPRoute serves `/ocsapi` and `/ocsinventory` without authentication — NOTES.txt warns when `httpRoute.enabled` and `ingress.basicauth.enabled` are both true
- Fixed: NOTES.txt rendering failed with `ingress.enabled: false` (undefined `service.type`); the fallback now prints a `kubectl port-forward svc/<fullname> 8080:80` command and Ingress URLs print host and path
- Fixed: the app image used an empty tag when `image.tag` was `""`; it now defaults to the chart `appVersion` (`2.12.3`)
- Fixed: `values.yaml` yamllint errors (comment spacing, `metrics` indentation) that failed `ct lint`; values are unchanged

### [1.3.4] — 2026-10-16
- Fixed: `README.md.gotmpl` used `chart.homepageSection`, which helm-docs 1.14.2 does not define (rendering aborted and truncated the README); switched to `chart.homepageLine`

### [1.3.3] — 2026-02-26
- Fixed `image.tag` — changed from hardcoded `"2.12.1"` to `""` (uses appVersion `2.12.3`)
- Updated metrics exporter image from `debian-11` to `debian-12`
- Added `values.schema.json` for values validation
- Added Artifact Hub annotations
- Added `ci/mariadb-values.yaml` for install testing
- Added `README.md.gotmpl` with TL;DR and database note

### [1.3.2]
- MariaDB dependency via OCI registry

### [1.3.x]
- Added Prometheus ServiceMonitor support for Apache exporter
- Added basic auth support for ingress paths

---

## pingvin-share

### [2.0.0] — 2026-11-19

**Breaking changes:**
- S3 storage: Pingvin Share X v2 transfers files directly to the bucket with presigned URLs, so the bucket needs a CORS policy for the Pingvin Share URL before upgrading (see the chart README "Upgrading from 1.x")
- The container applies database migrations at start (`prisma migrate deploy`) and Prisma has no down-migrations; back up `/opt/app/backend/data/pingvin-share.db` before upgrading — returning to a 1.x image requires restoring that backup

**Changes:**
- `appVersion` `v1.6.1` → `v2.1.1`; default image is now `smp46/pingvin-share-x:v2.1.1` — the previous default tag `v1.6.1` is not published for `smp46/pingvin-share-x`, so 1.x installs only pulled with an explicit `image.tag`; `helm upgrade` keeps that override, remove it to run v2.1.1
- Removed the unused nginx `emptyDir` volumes and mounts (`/var/lib/nginx`, `/var/lib/nginx/logs`, `/var/lib/nginx/tmp`, `/run/nginx`) left over from the nginx-based `stonith404/pingvin-share` image; Pingvin Share X serves through Caddy. Prompted by the nginx2root audit (CVE-2026-123007, CVE-2026-123634, CVE-2026-123633, CVE-2026-121810, CVE-2026-113425; fixed in nginx 1.31.9+ / 1.30.7+): no chart in this repository ships an nginx container, so no image change is needed
- `ci/default-values.yaml` keeps the chart-default `DATABASE_URL`, `DATA_DIRECTORY` and `API_URL` — the previous `/tmp` paths are read-only under `readOnlyRootFilesystem: true` (backend migrations failed, so readiness on `/api/health` never passed) and `http://pingvin-share:3000` does not name the Service under `ct install`'s generated release names
- Chart README regenerated: intro links Pingvin Share X; the `image.repository` row shows `smp46/pingvin-share-x` instead of the stale `stonith404/pingvin-share`; new "Upgrading from 1.x" section

### [1.8.0] — 2026-07-08
- Added HTTP→HTTPS redirect for Gateway API: new `templates/httproute-redirect.yaml` renders a secondary HTTPRoute `<fullname>-http-redirect` on the Gateway's HTTP (`:80`) listener with a `RequestRedirect` filter (`scheme: https`, `statusCode` default 301), reusing the app hostnames
- Added `httpRoute.httpsRedirect.*` values (`enabled` default true, `sectionName`, `statusCode`, optional `parentRefs`); on by default but scoped under `httpRoute.enabled`; reuses the app `parentRefs` with `sectionName` swapped to the HTTP listener
- Added loop-safety guards: the template `fail`s if the app route omits `parentRefs[].sectionName` (would bind all listeners incl. `:80`) or if the redirect and app `sectionName` collide (HTTPS→HTTPS loop); when no HTTP listener is named the redirect is skipped with a NOTES.txt warning
- Added `httpsRedirect` block to `values.schema.json` with `statusCode` constrained to the CRD enum `[301, 302, 303, 307, 308]`; documented the redirect in the chart README "Networking" section

### [1.7.0] — 2026-07-07
- Added Gateway API support: new `templates/httproute.yaml` (gated on `httpRoute.enabled`) renders an `HTTPRoute` (`gateway.networking.k8s.io/v1`) that attaches to a pre-existing Gateway via `httpRoute.parentRefs`; the chart does not create the Gateway and TLS is terminated at the Gateway listener
- Added `httpRoute.*` values (`enabled`, `parentRefs`, `hostnames`, `paths`, `annotations`) mirroring the `ingress.*` UX; existing `ingress.*` values unchanged and both toggle independently
- Added `httpRoute` block to `values.schema.json`; template `fail`s when `httpRoute.enabled` and any `parentRefs[].name` is empty (guards against a CRD-invalid HTTPRoute that would still pass `helm lint`)
- Added a "Networking: Ingress or Gateway API" section to the chart README documenting the Gateway API CRD prerequisite and a Cilium example

### [1.6.3] — 2026-07-07
- Fixed Caddy errors under `readOnlyRootFilesystem: true`; added `caddy-config` emptyDir at `/.config` and `caddy-data` emptyDir at `/.local` so Caddy can write config autosave and TLS storage lock files

### [1.6.2] — 2026-02-26
- Added maintainers block
- Added `values.schema.json` for values validation (enforces `replicaCount: 1`)
- Added Artifact Hub annotations
- Added `ci/default-values.yaml` for install testing

### [1.6.1]
- Initial chart version tracked in this repository

### [1.3.x]
- Added Prometheus ServiceMonitor support for Apache exporter
- Added basic auth support for ingress paths

---

## pingvin-share

### [1.6.2] — 2026-02-26
- Added maintainers block
- Added `values.schema.json` for values validation (enforces `replicaCount: 1`)
- Added Artifact Hub annotations
- Added `ci/default-values.yaml` for install testing

### [1.6.1]
- Initial chart version tracked in this repository
alidation (enforces `replicaCount: 1`)
- Added Artifact Hub annotations
- Added `ci/default-values.yaml` for install testing

### [1.6.1]
- Initial chart version tracked in this repository
