# Rule exclusions (opentide 1.6.0)

An exclusion removes matches that are expected on some tenants, for a stated reason, until a date. It only removes alerts. It lives in the rule's `configurations.<platform>.exclusions`, or in `.opentide/configurations/exclusions.toml` when several rules share it. It is not an object family.

## The rule entry

| Key | Meaning |
|---|---|
| `name` | Required, `^[a-z0-9][a-z0-9-]{0,62}$`, unique for one rule and platform across both places |
| `reason`, `owner` | Required. Never sent to the platform |
| `expires` | Last day it applies (`YYYY-MM-DD`, UTC). Required with `tenants`; at most `max_lifetime` ahead (`365d`) |
| `ticket` | Optional reference to the decision |
| `enabled` | `false` keeps the entry without applying it |
| `tenants` | Tenants of the block it applies to; left out, every one |
| `match` | Conditions that must all hold: a `field` of the platform's language and one of `is` (value or list), `contains`, `starts_with`, `ends_with`, `cidr` |
| `raw` | Instead of `match`: a filter in the platform's language. None on `harfanglab`, `sysdig`, or an `elastic` rule other than `esql` |
| `let` | KQL only, with `raw` |

Values are literal (`*`, `?` and `\` have no meaning) and strings compare without case. There is no regex or negation. What a platform cannot compile exactly is `exclusion_operator_unsupported`: do not widen the entry to get past it.

## The shared file

```toml
# .opentide/configurations/exclusions.toml
[[exclusions]]
name = "fabrikam-scanner"
reason = "The vulnerability scanner probes every host weekly."
owner = "fabrikam-soc"
expires = 2027-03-31

[exclusions.conditions]
tenants = ["fabrikam"]
flags = ["network-scan"]   # `rules` (uuids) or `flags` is required

[[exclusions.match.sentinel]]
field = "SourceIP"
cidr = "10.20.0.0/24"
```

`match` is a table by platform, because field names differ; the entry applies to the platforms it names. `conditions` takes `rules`, `flags`, `tenants` and `status`. The file has no `raw`, `let` or `tenants` on the entry itself. It is configuration: change it only when the person asks for a shared exclusion.

## Mode per platform

`opentide --json info` prints `platforms[].exclusions`.

| Platform | Mode | Compiled |
|---|---|---|
| `sentinel`, `microsoft_defender`, `splunk`, `sentinel_one`, `crowdstrike`, `carbon_black_cloud`, `graylog`, `exabeam`, `google_secops`, `datadog` | `inline` | yes |
| `elastic` | `inline` | yes, except `machine_learning` rules |
| `harfanglab` | `inline` for Sigma; YARA none | Sigma rules |
| `sysdig` | `native` (Falco exceptions) | yes |
| `bitdefender` | `unsupported` | never |

## Entries that would add alerts

A rule that alerts because something is missing, too few or new can alert *more* when events are taken away. Such an entry is `exclusion_adds_alerts`, from `validate`, the editor and deploy. The message quotes the text of the rule at fault and says what to do instead; `opentide explain exclusion_adds_alerts` shows each refused form. An entry from `exclusions.toml` that hits it can leave the rule out through `rules` or `flags`.

## Commands

| Command | Does |
|---|---|
| `opentide exclusions list` | Every entry, what it targets, whether it applies and is recorded as applied. `--expiring 30d`, `--expired`, `--tenant`, `--rule`, `--owner` |
| `opentide exclusions explain <rule> --tenant <tenant>` | Base query, entries, compiled query. `--platform` narrows. Exit 1 when an entry cannot be compiled |
| `opentide exclusions hygiene` | Reports targets whose tenant holds other exclusions than apply today. `--rearm` deploys them again (`--allow-bulk` for a first run), `--remove-expired` deletes expired entries |
| `opentide setup ci <github\|gitlab\|azure> --exclusions` | Adds the nightly job that runs hygiene, keeps an issue and opens a clean-up pull request |
| `opentide migrate --exclusions-owner <team> --exclusions-expire-in 90d` | Rewrites old Sentinel and Defender `query` / `tenant` entries. A dry run unless `--apply` |

`list`, `explain` and `hygiene` without flags read the repository only. `--rearm` deploys to tenants: run it only when the person asks.

An expired entry keeps applying on a tenant until the rule is deployed again, which is what the nightly job is for. Deploy records what it applied in `.opentide/states/exclusions/`: commit it with the deployment state, never edit it by hand.
