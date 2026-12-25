# Skills routing index

All paths are relative to this repository root. Each skill is a `skills/<name>/SKILL.md` file ([agentskills.io](https://agentskills.io/specification)).

## opentide authoring

| Skill | When to load |
|-------|--------------|
| `opentide-threat` | TVM from intelligence, TTP modelling, chaining |
| `opentide-objective` | DOM signals, methodology, data contracts |
| `opentide-rule` | MDR platform `configurations.*`, deployment payloads |
| `opentide-visibility` | Declaring collected log sources, assets, external detectors; grounding DOM data availability |

## Practice

| Skill | When to load |
|-------|--------------|
| `detection-engineering` | Lifecycle, hunt-to-rule, PR scope, platform matrix |
| `backtest` | Alert budgets, `opentide backtest`, `backtest.toml`, a rule that raises too many alerts |
| `lint` | A finding of `opentide lint`, an allow comment, a rule on a first-seen value, a parent process or a command-line option |
| `threat-hunting` | Hypotheses, ABLE, hunt → content conversion |
| `mitre-attack` | ATT&CK mapping, v19 baseline, coverage analysis |

## Languages and platforms

| Skill | When to load |
|-------|--------------|
| `kusto-query-language` | Any KQL — pair with a Microsoft platform skill |
| `microsoft-sentinel` | Sentinel tables, NRT, ASIM, TI |
| `microsoft-defender` | Advanced Hunting, Device* schemas, `microsoft_defender` custom detection rules |
| `entra-id` | Entra identity telemetry, ResultType, OAuth |
| `windows-event-logs` | Native Windows event IDs, audit policy |
| `splunk-spl-processing` | SPL, ES, tstats, correlation searches |
| `crowdstrike-falcon` | FQL, CQL, Custom IOA, Storyline |
| `carbon-black-cloud` | Watchlists, process_guid, Live Response |
| `sentinelone-singularity` | STAR rule bodies (S1QL 2.0), DVQL, PowerQuery, Storyline (not Microsoft Sentinel) |
| `harfanglab` | Sigma, RHQL, YARA |
| `elastic-security` | Elastic Security rules — Kuery, Lucene, EQL, ES\|QL, ECS |
| `sysdig-secure` | Sysdig Secure / Falco runtime rules |
| `bitdefender-gravityzone` | GravityZone custom detection rules, criteria, YARA |
| `graylog` | Graylog event definitions, Graylog search |
| `exabeam-siem` | Exabeam correlation rules, Exabeam Query Language |
| `google-secops` | Google SecOps (Chronicle) YARA-L 2.0, UDM |
| `datadog-cloud-siem` | Datadog Cloud SIEM detection rules, Datadog log search syntax |
| `okta-identity` | Okta System Log, impersonation, session theft |
| `amazon-web-services` | CloudTrail, IAM, GuardDuty |
| `microsoft-azure` | Activity Log, ARM, RBAC, Key Vault |
| `google-cloud-platform` | Cloud Audit Logs, IAM, GCP attack telemetry (pair with `google-secops` for YARA-L) |

## Defensive internals

| Skill | When to load |
|-------|--------------|
| `windows-internals` | Process chain, tokens, ETW, registry |
| `active-directory` | Kerberos, delegation, AD CS, GPO |
| `identity-providers` | OAuth/OIDC, SAML, PRT, federation |
| `network-protocols` | DNS, TLS, SMB, HTTP C2, RDP |
| `email-and-collaboration` | Exchange, M365 mail, Teams, Purview |
| `linux-internals` | Capabilities, auditd, eBPF, containers |
| `macos-internals` | launchd, TCC, Gatekeeper, Endpoint Security |

## Rule

Load the **narrowest** skill first. For KQL, always pair `kusto-query-language` with the relevant Microsoft platform skill.
