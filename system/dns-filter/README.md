# System-wide DNS filter (AdGuard Home + unbound + systemd-resolved)

Status: installed and verified on the author machine (2026-12-13); opt-in on a fresh machine with `DNS_FILTER=1 ./install.sh`.
Everything below that says "verify" is verified by `sushi-dns-check` after the install, not before.

## Decisions

| Topic | Decision |
|---|---|
| Filter / resolver | AdGuard Home (Arch `extra/adguardhome`), adblock-syntax lists, REST API for the widget |
| Upstream | local `unbound`, recursive from the root servers, DNSSEC validating, `127.0.0.1:5335` |
| AdGuard fallback upstream | DNS-over-TLS: `tls://dns.mullvad.net` (194.242.2.2, 2a07:e340::2, port 853), then `tls://dns.quad9.net`. Used only when unbound fails. Mullvad hostnames/IPs: mullvad.net/en/help/dns-over-https-and-dns-over-tls |
| System stub | systemd-resolved stays (127.0.0.53 + Docker listener 172.17.0.1), because it does per-link routing for `lan`, the tailnet and Docker |
| Default profile | Balanced (Strict is a switchable variant) |
| AdGuard DNS port | **127.0.0.1:5300**, not 5353: UDP 5353 is already bound on `0.0.0.0` by an mDNS listener on this laptop, so a second socket on 127.0.0.1:5353 would be ambiguous |
| AdGuard web UI/API | **127.0.0.1:3053**, loopback only, basic auth (3000 is the usual dev-server port) |
| Old network-panel "DNS provider" row | hidden (`dnsRowVisible: false` in the network panel): two writers for the upstream would fight |

## Architecture

```
 apps / glibc / browsers (non-DoH)                containers (dns 172.17.0.1)
          |                                                  |
          v                                                  v
   127.0.0.53 (resolved stub)  <------- 172.17.0.1 (resolved DNSStubListenerExtra)
          |
          |  systemd-resolved routing (per query, longest matching domain wins)
          |-- "lan" (search/routing domain on the wifi link) -------> router DHCP DNS   [link default route = OFF]
          |-- tailnet suffix (tailscale0, added by Tailscale) ------> 100.100.100.100 (MagicDNS)
          |-- everything else: global DNS= only ----------------+
                                                                  v
                                           127.0.0.1:5300  AdGuard Home  (lists, allowlist, stats, RAM-only log)
                                                                  |  upstream_dns
                                                                  v
                                           127.0.0.1:5335  unbound  (recursion from the roots, DNSSEC, qname-min)
                                                                  |  if unbound is down: fallback_dns
                                                                  v
                                           tls://dns.mullvad.net, tls://dns.quad9.net (DoT, port 853)

 AdGuard Home down?  resolved's global list is  127.0.0.1:5300, 9.9.9.9, 149.112.112.112  -> next server (fail-open)
```

## The bypass problem and the mechanism chosen

systemd-resolved(8) "Protocols and routing": a query that matches no routing domain is sent "to all DNS
servers that are configured on links configured as the default route, **as well as** the globally
configured DNS server", in parallel, first answer wins. The wifi link gets the router's DNS from DHCP
and NetworkManager marks it `Default Route: yes` (observed with `resolvectl status`). So with only a
global `DNS=127.0.0.1:5300` every query would also race to the router and the filter would be
bypassed roughly half of the time. Rejected alternatives:

- `ipv4.ignore-auto-dns` (nm-settings): also drops the router DNS, so `lan` stops resolving.
- negative `ipv4.dns-priority` (nm-settings): makes that link *exclusive* for all DNS, the opposite of what we want.
- global `Domains=~.`: ties with the link's default route instead of beating it.
- NetworkManager has no property for resolved's per-link DefaultRoute (checked `man nm-settings`).

Chosen (resolved.conf(5), resolved(8), resolvectl(1)): "in order to avoid a specific link receiving any
DNS traffic not matching any of its configured routing domains, do not make it a default route."

1. `systemd/resolved.conf.d/30-sushi-dns-filter.conf`: global `DNS=127.0.0.1:5300 9.9.9.9 149.112.112.112` (port syntax `IPv4:port` is documented in resolved.conf(5) of the installed systemd 262; it exists since 247).
2. `sushi-dns-enforce apply` runs `resolvectl default-route <link> no` on every link that has DNS servers and no explicit `~.` domain. The `lan` search/routing domain stays, so `*.lan` and single-label names still go to the router; everything else only has the global scope as candidate. Skipped on purpose: loopback, docker/bridge/veth, `tailscale*` (Tailscale manages MagicDNS and exit-node DNS itself), and any link with an explicit `~.` (VPN / manual choice: reported by the check as a warning-level decision, not overridden).
3. It is re-run by: the NetworkManager dispatcher (`up`, `dhcp4-change`, `dhcp6-change`, `reapply`, `connectivity-change`, `vpn-*`) because NM re-pushes link DNS and resets the flag; and by `sushi-dns-watch.timer` every 60 s as a safety net.
4. `sushi-dns-check` proves it from the application side: `resolvectl query app-measurement.com` must come back blocked, and no link may have `Default Route: yes`.

Docker needs nothing extra: `daemon.json` `dns: 172.17.0.1` reaches resolved's extra stub and then this same routing. Docker's embedded DNS (127.0.0.11) resolves container names itself and forwards the rest to 172.17.0.1.

### Fail-open and its cost

- AdGuard Home down: resolved gets ICMP refused/timeouts from 127.0.0.1:5300 and moves to 9.9.9.9 (Quad9, plain DNS). Resolution continues, **unfiltered and unencrypted** until the filter is back. `FallbackDNS=` cannot do this job: resolved(8) uses it only when no other DNS is known.
- Mullvad has no plain-DNS service (its guide says the IPs are for DoH/DoT only), and resolved.conf has no per-server DoT, so the resolved-level fallback is Quad9 plain. The DoT Mullvad/Quad9 fallback is inside AdGuard Home (unbound down).
- resolved is **sticky**: it keeps using the last working server. After a fail-open switch it would stay on Quad9 even when AdGuard returns. Two repairs: the adguardhome unit has `ExecStartPost=+...sushi-dns-enforce kick` (3 s after every start), and `sushi-dns-watch.timer` runs `watch` each minute: if the filter answers but resolved's current global server is not 127.0.0.1, it restarts systemd-resolved and re-applies the default-route flag.
- Slowness can also trigger the switch (a cold recursive lookup above resolved's timeout); the watchdog repairs that within a minute. Trade-off accepted for availability.
- Residual window: while the filter is down the machine is unfiltered. The widget should show state `off`.

## Files

```
adguardhome/AdGuardHome.yaml.tmpl   config template (Balanced), no secrets; rendered by the installer
adguardhome/strict.yaml.part        Strict variant (filter set); profiles.json = id sets used by sushi-dns-profile
adguardhome/allowlist.txt           allow rules (@@||domain^), commented
unbound/unbound.conf (+unbound.conf.d/)  recursive resolver on 127.0.0.1:5335
systemd/resolved.conf.d/            global DNS= (filter first, fail-open servers after)
systemd/adguardhome.service.d/      ordering after unbound, restart policy, memory cap, hardening, kick-after-start
systemd/unbound.service.d/          Before=adguardhome, restart, hardening
systemd/system/sushi-dns-watch.*    1-minute watchdog timer
networkmanager/dispatcher.d/        re-applies default-route off after NM changes
bin/sushi-dns-{install,rollback,check,status,pause,profile,enforce,probe}
tests/run-tests.sh, mock-agh.py, fixtures/*.json   offline tests and mock API for the widget
```

Install locations (the repo is the source, nothing is edited in place): `/usr/local/bin/sushi-dns-*`, `/etc/systemd/resolved.conf.d/30-sushi-dns-filter.conf`, `/etc/systemd/system/{adguardhome,unbound}.service.d/10-sushi.conf`, `/etc/systemd/system/sushi-dns-watch.*`, `/etc/NetworkManager/dispatcher.d/90-sushi-dns-filter`, `/etc/unbound/{unbound.conf,root.hints,unbound.conf.d/}`, trust anchor `/var/lib/sushi-dns-filter/unbound/root.key`, `/var/lib/adguardhome/AdGuardHome.yaml` (0600, owner adguardhome), `/var/lib/sushi-dns-filter/` (backups), `~/.config/sushi/dns-filter.env` (0600), optional `~/.config/sushi/dns-allowlist.txt`.

## Lists

Balanced (enabled; adblock syntax; update every 12 h; about 0.5M rules, a few hundred MB RAM, unmeasured):

| id | list | URL |
|---|---|---|
| 1001 | HaGeZi Pro (the author's recommended default) | https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock/pro.txt |
| 1002 | HaGeZi TIF **Medium** | .../adblock/tif.medium.txt |
| 1003 | HaGeZi DoH servers (bypass prevention) | .../adblock/doh.txt |
| 1004 | HaGeZi native tracker: TikTok | .../adblock/native.tiktok.txt |

TIF Medium rather than Mini or full: Mini (126k) misses much of the second-tier malware/phishing feeds; the full list (832k) needs about 2 GB RAM in AdGuard Home for marginal gain on a laptop; Medium (264k) is the middle. Native trackers: only TikTok is on (a third-party tracker no site needs). Apple and Microsoft (Windows/Office/MSN) are off because they can block sync, update or Microsoft 365 web endpoints; Samsung, Amazon, Xiaomi are off because this machine does not run those platforms; all remain defined (ids 1020-1025) for the widget to toggle. All 14 URLs returned HTTP 200 on 2026-12-13 (list pages: github.com/hagezi/dns-blocklists). Lists are fetched at runtime; no list content is committed (HaGeZi is GPL-3.0, with upstream data under its own terms).

Strict (`sushi-dns-profile strict`): Pro++ (1010), TIF full (1011), DoH/VPN/Tor/proxy bypass (1012), Fake (1013), native Apple/Microsoft/Samsung/Amazon/Xiaomi and aggressive TikTok (1020-1025). About 1.3M rules, expect breakage, needs RAM (unit cap `MemoryMax=2G`). Optional policy lists (gambling, social, NSFW, anti-piracy) are not enabled anywhere.

Allowlist: `adguardhome/allowlist.txt` is rendered into `user_rules` at first install. After that the live config is the source of truth (widget "allow" actions edit it); `sushi-dns-install --sync-allowlist` merges new repo rules in through the API. A first-time blocked-name test: `app-measurement.com` (verified in HaGeZi Pro). `doubleclick.net` itself is not in Pro, only subdomains.

## Ports

| Port | Owner | Exposed |
|---|---|---|
| 127.0.0.53:53, 127.0.0.54:53, 172.17.0.1:53 | systemd-resolved (existing) | local / Docker bridge |
| 127.0.0.1:5300 udp+tcp | AdGuard Home DNS | loopback |
| 127.0.0.1:3053 tcp | AdGuard Home web UI + API | loopback |
| 127.0.0.1:5335 udp+tcp | unbound | loopback |

## Query flow examples

- `github.com`: app -> 127.0.0.53 -> no routing domain matches -> global scope -> AdGuard (allowlisted) -> unbound -> roots/TLD/authoritative, DNSSEC validated -> answer.
- `app-measurement.com`: ... -> AdGuard matches `||app-measurement.com^` -> `0.0.0.0` (TTL 10 s); never reaches unbound.
- `printer.lan` / `router`: single-label or `.lan` -> wifi link (search/routing domain `lan`) -> router. No filtering; this is local traffic.
- `<host>.<tailnet>.ts.net`: tailscale0's routing domain -> 100.100.100.100. (Not filtered.)
- `dnssec-failed.org`: unbound validation fails -> SERVFAIL all the way back.

## Profiles

`sushi-dns-profile balanced|strict|show` flips the enabled lists through `filtering/set_url` and triggers a refresh (no root). `sushi-dns-pause <seconds|off|on>` uses `POST /control/protection {enabled, duration(ms)}`; resolution keeps working while paused. `sushi-dns-status` prints one JSON object (fields: state protected|paused|degraded|off, service_active, protection_enabled, paused_until, pause_remaining_s, queries_today, blocked_today, blocked_percent, avg_processing_ms, upstream{unbound,filter}, lists[{id,name,rules,last_updated,age_h}], lists_oldest_age_h, leak, version); when AdGuard is down it answers `state: off` instead of failing. Real field names follow AdGuard's openapi.yaml; sample payloads are in `tests/fixtures/` and `tests/mock-agh.py` serves them (`python3 tests/mock-agh.py 3999`, basic auth `mock:mock`).

## Widget (`sushi.dns-shield`)

Bar widget + popout in `desktop/share/shell/plugins/panels/dns-shield/` (manifest, `Service.qml`, `Panel.qml`, `Model.js`, `tests/model.test.js`; run `node tests/model.test.js`). Placed next to the network widget in the default `shell.json`; it hides itself when `sushi-dns-status` is missing or there is no credentials file (a machine without the filter).

- Data flow: QML only runs helper scripts (`sushi-dns-status` polled every 60 s idle / 10 s while the panel is open, setting `pollIntervalSec`; actions `sushi-dns-pause`, `sushi-dns-profile`, `sushi-dns-update`, `sushi-dns-allow <domain>`). The scripts read `~/.config/sushi/dns-filter.env` themselves; no credentials, URLs or client addresses reach QML. No extra daemon.
- Bar states: protected (theme green, shield-check), paused (theme yellow, half shield + minutes left), degraded (yellow toward red, shield-alert: unbound down, fail-open in use, link leak, lists older than 3 days, or AdGuard unreachable while names still resolve), off (red, shield-off). The icon pulses when the blocked counter rises. Tooltip `blocked N / total M (P%)`; setting `showPercent` adds the percentage next to the icon. Middle click: pause 5 min / resume; right click: refresh.
- Panel: counters, 24 h chart, top 8 blocked domains, blocked-by-list (from the RAM-only query log), pause 5 min / 1 h / turn off, Balanced/Strict (Strict asks for confirmation), filter list ages with "Update now", recent blocks with "Allow", and the resolution path line. Keys: `o` toggle, `p`/`P` pause 5 min/1 h, `u` update lists, `b`/`s` profile, `r` refresh, `w` open the AdGuard Home web UI in the browser (button "Open AdGuard UI" runs `sushi-dns-ui`; `--print` prints the URL; login is in `~/.config/sushi/dns-filter.env`), `esc` close.
- Privacy: nothing is stored by the widget; recent blocks and top lists come from AdGuard's in-memory log and carry domain, list name and age only.
- Installed with the DNS filter step (`sushi-dns-install` puts the helpers in `/usr/local/bin`); the plugin ships with the shell tree.

## Root steps (what the user approves)

`sushi-dns-install --dry-run` prints the exact list. In order:
1. `snapper -c root create` (pre-change snapshot);
2. `pacman -S --needed adguardhome unbound python-bcrypt`;
3. write `/etc/unbound/{unbound.conf,root.hints,unbound.conf.d/10-root-hints.conf}` (original unbound.conf backed up in `/var/lib/sushi-dns-filter/`; `unbound-anchor -a /var/lib/sushi-dns-filter/unbound/root.key`);
4. create credentials: `~/.config/sushi/dns-filter.env` (0600, random password; only a bcrypt hash goes into the live `/var/lib/adguardhome/AdGuardHome.yaml`, 0600);
5. install drop-ins, dispatcher script, watch timer, the scripts in `/usr/local/bin`, `systemctl daemon-reload`, enable `NetworkManager-dispatcher`;
6. `systemctl enable --now unbound adguardhome`, wait until both answer, **then** activate the resolved drop-in and `systemctl restart systemd-resolved`, `sushi-dns-enforce apply`, enable `sushi-dns-watch.timer`;
7. `sushi-dns-check --wait`; **automatic rollback if it fails** (also on any error after the switch-over).

Before step 6's switch nothing changes DNS behaviour, so a failure earlier leaves the system as it was (plus installed packages/units). The installer refuses to run unless it is root or `sudo -n true` works.

## Rollback

`sudo sushi-dns-rollback` (add `--purge` to also delete `/var/lib/adguardhome` and the credentials): disables the timer and both services, removes the drop-ins/dispatcher/timer, restores the original `unbound.conf`, restarts resolved, `nmcli device reapply` on connected devices so NetworkManager re-pushes its normal DNS, then proves `archlinux.org` resolves. Heavier hammer: restore the snapper snapshot taken in step 1. `resolv.conf` is never touched (it keeps pointing at the resolved stub), so applications never notice.

## Test plan

1. Offline (no root): `tests/run-tests.sh`.
2. After install: `sushi-dns-check --wait`. Covers: services, unbound and AdGuard answering directly, AD flag + bogus-DNSSEC rejection (`dnssec-failed.org`, `sigfail.verteiltesysteme.net` expect SERVFAIL), rule count > 1000 and `check_host` block verdict, block response, normal domain, **system-path block test** (bypass), no link with default route, `lan` router reachability, tailnet name if Tailscale runs, Docker stub.
3. `sushi-dns-check --failover` (needs `sudo -n`): stops adguardhome 10 s, requires resolution to keep working, restarts it and requires the block to return within 80 s.
4. Manual: `resolvectl status` (global servers, `Default Route: no` on the wifi link), join a captive-portal network, reconnect wifi (the flag must be off again within seconds), bring Tailscale up and run `resolvectl query <machine>.<tailnet>.ts.net`, `docker run --rm alpine nslookup archlinux.org`.

## Privacy notes

- Query log: RAM only (`file_enabled: false`, 1000 entries, 24 h), client IPs anonymised (`anonymize_client_ip`). Statistics are aggregate counters/top-domains with 24 h retention in `/var/lib/adguardhome/data/stats.db`; clear with the UI/API (`/control/stats_reset`, `/control/querylog_clear`).
- Safe-search, parental control, browsing security off (the last two would send hashes/lookups to AdGuard); update check off (`--no-check-update`); client whois/rDNS off; private rDNS resolvers off.
- Recursion from the roots means no single resolver sees your whole query stream; the root/TLD/authoritative servers see names (qname minimisation reduces what they see) from your IP. Alternative for those who prefer a provider: set `upstream_dns` to `tls://dns.mullvad.net`.
- Bootstrap DNS (Quad9, plain) sees only the hostnames of the DoT upstreams and the list CDN. Fail-open Quad9 sees everything while the filter is down.
- No secrets in the repo: credentials live in the 0600 env file and the 0600 live config; `tests/run-tests.sh` greps for bcrypt hashes.

## Risks

- **Captive portals**: portal DNS hijack plus DNSSEC validation can fail in unbound; and DoT is blocked until login. Use `sudo sushi-dns-enforce release [seconds]` (router DNS gets ordinary queries for N seconds, default 600, then reverts) and `sushi-dns-pause`. Connectivity-check hosts are allowlisted so NetworkManager keeps working.
- **DoH browsers** (Firefox/Chrome "secure DNS") bypass everything. List 1003 blocks DoH hostnames, but not hard-coded IPs; also set the browser policy (Firefox `network.trr.mode`=5, Chrome `DnsOverHttpsMode`=off). Policy `DnsOverHttpsMode`=off is now set for Chromium, Brave and Vivaldi (`system/overlay/etc/{chromium,brave,vivaldi}/policies/managed/50-sushi-dns.json`); verify at chrome://policy, brave://policy, vivaldi://policy. Firefox is not installed, so no policy. Strict adds the VPN/proxy bypass list.
- **Tailnet / Docker / internal domains**: all depend on resolved routing domains, not on AdGuard. An internal corporate domain behind a VPN must come with its own routing domain on that link (`~internal.example`, set by the VPN client or `resolvectl domain`); it is then routed there and not filtered. Anything that carries `~.` (VPN with full-tunnel DNS, Tailscale exit node) deliberately keeps its routing and wins over the filter: check output shows it.
- **IPv6**: resolved sends AAAA/A through the same global scope; no IPv6 listener is needed. Router-advertised DNS (RDNSS) lands on the same link and is covered by `default-route no`. unbound uses IPv6 outbound only if reachable.
- **mDNS / port 5353**: unrelated to this chain; resolved has LLMNR/mDNS off.
- **Config drift**: AdGuard rewrites its own YAML; the template is applied once. `--reset-config` re-renders (old file backed up).
- **Schema**: template targets AdGuardHome schema_version 35 (master config structs, 2026-12). If the packaged 1.0.2 differs, AdGuard migrates it on first start; if it refuses, run `adguardhome --check-config` and adjust.
- **Verified on the first install (2026-12-13)**: unbound and AdGuard syntax (schema accepted by AdGuardHome 1.0.2), snapper config `root`, python-bcrypt; resolved failover; NetworkManager does re-push `Default Route: yes` after a resolved restart (enforce loop re-applies within seconds). Fixes found: trust anchor must live in a directory the unbound user can write; `harden-referral-path` breaks TLD DNSKEY validation; NetworkManager's connectivity check resolves per link and needs a routing domain for its host (enforce adds it).

## Sources

Arch wiki: AdGuard Home, Unbound, systemd-resolved, NetworkManager (wiki.archlinux.org); man pages resolved.conf(5), systemd-resolved(8) "Protocols and routing", resolvectl(1), nm-settings(5) (`ipv4.dns-priority`, `ipv4.ignore-auto-dns`, `ipv4.dns-search`), NetworkManager.conf(5); AdGuard Home wiki Configuration and `openapi/openapi.yaml`, `internal/home/config.go` (master); unbound.docs.nlnetlabs.nl (unbound.conf, unbound-anchor); Arch package sources (`adguardhome.service`); HaGeZi dns-blocklists README (github.com/hagezi/dns-blocklists); Mullvad DNS guide (mullvad.net/en/help/dns-over-https-and-dns-over-tls).
