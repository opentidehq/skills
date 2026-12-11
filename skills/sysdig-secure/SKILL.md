---
name: sysdig-secure
description: "Sysdig Secure and Falco detection engineering for opentide `configurations.sysdig` blocks (platform::sysdig::1.1). Covers the Falco rule language (conditions, operators, macros, lists, exceptions, tunings through append_to_rule), the eleven Sysdig event sources and the policy type each joins, field classes, evt.type-first performance discipline, priority and output templates, container and Kubernetes context, and Sysdig Secure runtime policies. Explains what opentide derives and deploys through the Sysdig Secure runtime API (block macros and lists expanded into the condition, policies by id keyed by type, membership reconciled against deployment state, renames as replacements, the tenant snapshot), and that checking is offline only, through the analysis engine: no live validation and no opentide query. Includes anti-patterns, cross-platform entity alignment and an authoring checklist. Use when authoring, tuning, converting or reviewing Falco rules for Sysdig Secure in opentide detection rules."
---

# Sysdig Secure (Falco) — content authoring

Sysdig Secure runs Falco. An opentide `configurations.sysdig` block is one Falco rule —
a condition, its exceptions, and the macros and lists only that rule uses — or a tuning
of an existing rule. opentide deploys it through the Sysdig Secure runtime API and adds it
to runtime policies; it never runs a search on Sysdig.

Pair this skill with `opentide-rule` (structure and placement of the detection rule),
`linux-internals` (process model, namespaces, eBPF and where Falco sits among Linux
sensors — not repeated here), `detection-engineering` and `mitre-attack`.

---

## 1. Resolve the block's structure from the engine

Do not author the block from memory and do not expect a field table here: the block is
versioned with the engine. Resolve it, stopping at the first that answers:

1. MCP: `opentide://schemas/rule` (the `sysdig` property under `configurations`),
   `opentide://templates/rule`, and `opentide://platforms`.
2. `.opentide/schemas/` and `.opentide/templates/` in the repository, for the declared
   `metadata.schema`.
3. `opentide generate`, or scaffold one with `opentide new --platform sysdig`.

`opentide --json info --platform sysdig` reports the capability flags. Today they read
`can_deploy: true`, `can_validate: false`, `can_query: false` — believe the command, not
this sentence, if they ever differ.

The configuration key is exactly `sysdig` (schema `platform::sysdig::1.1`; a block that still
declares `platform::sysdig::1.0` is read under 1.1's rules). Tenants live in
`platforms/sysdig.toml` (`opentide setup --sysdig`): a regional `url`, an `api_token` that
must be a `$NAME` placeholder, `tags` added to every rule, and default `policies` **keyed by
policy type**, each entry a Sysdig policy **id** with an optional `name` label:

```toml
[tenants.setup.policies]
falco = [{ id = 101, name = "opentide runtime detections" }]
awscloudtrail = [{ id = 102, name = "opentide AWS detections" }]
```

A rule's source picks its entry (`syscall` → `falco`, `awscloudtrail` → `awscloudtrail`, …).
A policy given by name is refused: on a block, `sysdig_policy_id`; in the tenant setup,
`sysdig_tenant_policies`. Look the id up in the Sysdig console (or `GET /api/v2/policies`)
and write it, with the name as a trailing comment: `- 101  # opentide runtime detections`.
`source: aws_cloudtrail` is refused too (`sysdig_source_unknown`): Sysdig stores such a rule
but never runs it. Write `awscloudtrail`. There is no migration command for either.

`opentide sync sysdig` writes a committed, read-only snapshot of a tenant to
`.opentide/catalogs/sysdig/<tenant>/` (policies, rule names, macros, lists). With it,
validation checks policy ids, types and Sysdig management, warns on a disabled policy
(`sysdig_policy_disabled`) and on a rule name already taken, and resolves a rule's bare
macro and list names and its `append_to_rule` against the snapshots of the tenants it
deploys to (§4). Editors complete a block's policy ids by name from it. Re-sync when the
tenant changes: `opentide sync sysdig --check` exits 1 with `sysdig_snapshot_drift` when the
snapshot is stale, and a tenant that cannot be read fails with `sysdig_sync_failed` and keeps
its old snapshot. The snapshot holds the tenant's macro
conditions, Sysdig's published ones included: keep it in a private repository.

---

## 2. Surface map

| Surface | What it is | Who owns it |
|---|---|---|
| **Falco rule** | `condition` + `output` + `priority` + `source` + `tags` (+ `exceptions`) | The opentide block |
| **Macro** | A named condition fragment, referenced as a bare identifier | Block-private (`macros`), or the tenant / Falco defaults |
| **List** | A named set of values, referenced inside `in (…)` | Block-private (`lists`), or the tenant / Falco defaults |
| **Exception** | Structured `fields` / `comps` / `values` that Falco turns into `and not (…)` | The block |
| **Tuning** | Appends a condition and/or exceptions to an existing rule (`append_to_rule`) | The block; the tuned rule is Sysdig's or Falco's |
| **Policy** | Groups rules **of one type**; holds scope, actions and notifications. A rule runs only through a policy | Sysdig Secure. opentide only joins and leaves rule names, by policy id, never a Sysdig-managed policy |
| **Event source** | Where events come from: `syscall` (default), `awscloudtrail`, `azure_platformlogs`, `azure_entra`, `gcp_auditlog`, `k8s_audit`, `okta`, `github`, `windows`, `guardduty` (`observation` is Sysdig's own: custom rules are refused) | Agent and Sysdig cloud configuration |

A rule that no policy names does not alert, so a new rule must resolve to at least one policy
(`sysdig_policy_required`): its block `policies` (ids), else the tenant's entry for its
source's type. Each target policy must exist, have the source's type, and not be
Sysdig-managed. Policy scope, actions (for example stopping a container or taking a capture)
and notification channels are set in Sysdig Secure, not by opentide.

| `source` | Policy type |
|---|---|
| `syscall` | `falco` |
| `awscloudtrail`, `azure_platformlogs`, `azure_entra`, `gcp_auditlog`, `k8s_audit`, `okta`, `github`, `windows`, `guardduty` | the type of the same name |
| `observation` | `falco`, Sysdig-managed rules only (`sysdig_source_managed_only`) |

---

## 3. What opentide deploys and stores

Deploy builds an `/api/secure/rules` body (`ruleType: FALCO`); `opentide deploy --dry-run`
shows it under `payloads.sysdig[].api_request`. Read the dry-run before the first real
deploy of any new block.

| Falco / Sysdig field | Comes from |
|---|---|
| `name` | Block `name`, else the detection rule's `name`. A tuning sends the tuned rule's name |
| `description` | The detection rule's `description`, whitespace collapsed |
| `condition` | Block `condition`, lines stripped and joined with single spaces, block lists and macros written in (§6) |
| `priority` | Block `priority`, else `response.alert_severity` (Critical→CRITICAL, High→ERROR, Medium→WARNING, Low→NOTICE, Informational→INFORMATIONAL), else WARNING |
| `output` | Block `output` on one line, else `<name> \| <default fields>` for `syscall`, `k8s_audit` and `awscloudtrail`; **any other source gets the bare name** |
| `tags` | Block `tags`, then ATT&CK technique ids (including those inherited through `detection_model`), `mitre_<tactic>` tags, a maturity tag (`maturity_stable`, `maturity_incubating` or `maturity_sandbox`, from the status strategy), then the tenant's `tags` |
| `source` | Block `source`, default `syscall` |
| `minimumEngineVersion` | Block `minimum_engine_version`, only when set |

Lifecycle, per tenant, planned from deployment state before any request. State records, per
rule and tenant, `{id, name, policies}`: the Sysdig rule id, its deployed name, and the policy
ids opentide put it in. A tuning's binding adds `tuning: true`. While a rename's replacement
is unfinished it also holds `replaces` and `replaces_name`, the old rule's id and name.

- **Preflight** — before any write: each target policy exists, has the source's type, and
  is not Sysdig-managed; before a create, the rule name is free on the tenant (Sysdig's own
  rule names count: *Terminal shell in container* is taken). A disabled policy is a warning
  (`sysdig_policy_disabled`): the rule joins it, and runs once it is enabled.
- **Create** — POST the rule, record its id and name, then join its policies.
- **Update** — GET by id; no PUT when nothing changed; otherwise PUT with the version read,
  and check Sysdig kept it (`sysdig_rule_write_dropped` when it silently did not).
- **Reconcile** — every deploy joins the desired policies and leaves the ones it recorded
  that are no longer desired. A policy someone joined by hand is left alone and reported
  (`sysdig_policy_unrecorded`). Moving a rule between policies is one deploy.
- **Rename** — Sysdig keeps a rule's name on update, so a rename is a **replacement**: the
  new rule is created and joined first, and only then does the old one leave its policies
  and get deleted. An interrupted run (`sysdig_deploy_partial`) is finished by the next one.
- **Disablement** — the rule leaves every recorded and desired policy, so it stops alerting;
  a hand-made membership keeps it running there, and deploy warns. A tuning cannot be
  disabled: it is deleted and its id forgotten.
- **Delete / prune** — leave **every** policy that holds the rule (Sysdig refuses to delete a
  held rule), then delete it, then forget the id. A tuning leaves no policy: the policies that
  hold its name hold the tuned rule. The binding's `tuning` says so, so pruning an orphan
  needs no read.
- **Rule gone on Sysdig (404)** — recreated with a warning (`sysdig_rule_recreated`), or,
  under disablement, the stale id is forgotten.

A failed rule is recorded and the run carries on; a refused token (401/403) or an
unreachable tenant fails every rule on that tenant. Tunings join no policy — the tuned
rule's membership already applies.

---

## 4. Checking: offline only

| Check | Sysdig |
|---|---|
| `opentide validate` (schema + `queries`) | ✅ block constraints and the Falco condition |
| `opentide lint` | ✅ Falco warnings (performance, deprecated fields, unknown macros) |
| `opentide validate query --platform sysdig [--file x.falco]` | ✅ offline, analysis engine |
| `opentide validate query --platform sysdig --live` | ❌ `supported: false` — Sysdig has no rule preview |
| `opentide query --platform sysdig` | ❌ exits `2`: there is no query runner |
| Editor (`opentide lsp start`) | ✅ diagnostics, hover and completion on `condition`, exceptions, macros, lists, `output` |

Never claim a rule was validated live, and never fabricate a result for `--live` or
`opentide query`. The engine ports libsinsp's parser and compiler and Falco's rule
loader, and checks against a catalogue of libsinsp and published-plugin fields and the
Falco default rules. Two consequences:

- A **field that only the Sysdig agent adds** is reported as unknown (an error), as Falco
  OSS would. Do not paper over it; confirm the field in Sysdig's documentation and say so
  in the review.
- An **unknown macro, list or tuned rule** (`falco_unknown_macro`, `falco_unknown_list`,
  `falco_unknown_rule`) depends on the snapshot. Without one, the name resolves against the
  block, then the Falco defaults, and a miss is a warning: the tenant may define it, as Sysdig
  does for its managed macros. With a committed snapshot, the name resolves against the block,
  then the snapshot of every tenant the rule deploys to. The Falco defaults are not consulted,
  since a default the tenant does not serve cannot be used there. A miss is an **error** that
  names each tenant lacking it. Commit snapshots so this check is real.
- A **field the source does not serve** is `falco_unknown_field`, an error, since Sysdig
  refuses the rule. There are two exceptions, both warnings because Sysdig accepts the rule:
  anywhere under `azure_platformlogs`, which Sysdig does not validate, and in an
  `awscloudtrail` `output`, whose outputs Sysdig does not validate.

Frequent codes, with the fix (full list and examples: opentide's diagnostics reference,
`falco_*` and `sysdig_*`):

| Code | Fix |
|---|---|
| `falco_no_evttype` | Narrow with `evt.type` or a macro that does (§5) |
| `falco_misplaced_list` | Write `in (my_list)`, never `in my_list` or a list as a macro |
| `falco_regex_simple` | Use `=`, `contains`, `startswith` or `endswith` instead of `regex` |
| `falco_field_as_value` | Compare two fields with `val(other.field)` |
| `falco_newer_syntax` | `join`, `concat`, `getopt` need a recent agent: confirm the fleet runs one, or rewrite |
| `falco_modifier_unsupported` | Sysdig refuses the modifiers `oneof`, `anyof`, `allof` on every source, in a condition or exception `comps`: rewrite with `in (…)` or several checks |
| `falco_bare_list_operand` | Under `k8s_audit`, a list operator takes a parenthesised list: `ka.verb in (create)`, never `in create` or `in my_list` |
| `falco_operator_type` | The operator does not fit the field's type; `evt.around[N]` takes only `=` |
| `falco_deprecated_field` | `evt.dir`, `evt.latency*` no longer carry a value: drop the check |
| `falco_unsafe_na_check` | Do not test `ka.` / `jevt.` fields against `<NA>`; use `exists` |
| `falco_append_condition` | A tuning's condition starts with `and` (or `or`); a new rule's must not |
| `sysdig_rule_shape` | A new rule needs a non-blank `condition`; a tuning needs a condition, exceptions, or both |
| `sysdig_tuning_keys` | A tuning inherits `output`, `priority`, `policies`, `source` and `name`: remove them |
| `sysdig_definition_order` | A block macro may use only macros defined **before** it |
| `sysdig_list_in_value` | A block list name inside an exception value must be the whole value, under a list comparison |
| `sysdig_source_unknown` | Use a Sysdig source; `aws_cloudtrail` is `awscloudtrail` |
| `sysdig_policy_id` | Policies are positive integer ids, each once: write `- 101  # policy name` |
| `sysdig_policy_required` | Give the block `policies`, or the tenant an entry for the source's policy type |
| `sysdig_policy_type_mismatch` | Pick a policy of the source's type (`falco` for `syscall`) |
| `sysdig_policy_managed` | Sysdig-managed policies take no custom rules: use a policy made in the console |
| `sysdig_policy_disabled` | The policy is disabled on the tenant: the rule deploys but does not run until it is enabled |
| `sysdig_rule_name_taken` | Rename the rule (shared `name`): names are unique on a tenant, Sysdig's included |

---

## 5. Writing conditions

Operators (from libsinsp): `=`/`==`, `!=`, `<`, `<=`, `>`, `>=`, `contains`, `icontains`,
`bcontains`, `startswith`, `bstartswith`, `endswith`, `glob`, `iglob`, `regex`, `in`,
`intersects`, `pmatch`, `exists`; boolean `and`, `or`, `not`; transformers `tolower`,
`toupper`, `b64`, `basename`, `len` and (newer agents) `join`, `concat`, `getopt`;
`val(field)` on the right-hand side. Which operator applies to which field type is checked
by the engine (`falco_operator_type`) — hover the field rather than guessing. Falco also
parses operator modifiers (`startswith anyof (…)`), but Sysdig refuses them on every source.

### Performance discipline

1. **Scope by event type first.** Falco buckets rules by `evt.type`; a rule it cannot
   narrow runs on every event (`falco_no_evttype`). Start with `evt.type in (…)` or a
   macro that wraps it: `spawned_process` (`execve`, `execveat`), `open_write`,
   `open_read`, `outbound`, `inbound_outbound`, `rename`, `remove`, `mkdir`.
2. **Positive event types only.** `evt.type != open` matches almost every syscall.
3. **Parenthesise `or`.** `and` binds tighter: `spawned_process and proc.name = curl or
   proc.name = wget` matches *every* `wget` event of any type. Write
   `spawned_process and proc.name in (curl, wget)`.
4. **Most selective positive filters next**, then exclusions.
5. **Cheap operators.** `startswith` / `endswith` over `contains`; `regex` is the slowest
   check. Sets of values go in a list with `in`; sets of path prefixes with `pmatch`.
6. **`and not (…)`, not `or` with negation.**
7. **Beware high-volume syscalls** (`read`, `write`, `sendto`, …): CPU cost and
   kernel-side drops on busy nodes.

### Field classes

Fields are per event source. Learn the classes, then resolve the exact field with editor
hover/completion or Falco's *Supported Fields* reference.

| Prefix | Source | Covers |
|---|---|---|
| `evt.*` | all (`evt.hostname`, `evt.time`) / `syscall` (`evt.type`, `evt.arg.*`, `evt.res`) | The event itself |
| `proc.*`, `thread.*` | `syscall` | Process, parent (`proc.pname`), ancestors (`proc.aname[N]`), `proc.exepath`, `proc.cmdline`, `proc.args`, `proc.tty`, `proc.is_exe_upper_layer` |
| `user.*`, `group.*` | `syscall` | `user.name`, `user.uid`, `user.loginuid` (the audit uid, stable across `sudo`) |
| `fd.*`, `fs.path.*`, `fdlist.*` | `syscall` | Files (`fd.name`, `fd.directory`, `fd.filename`) and sockets (`fd.sip`, `fd.sport`, `fd.rip`, `fd.l4proto`) |
| `container.*`, `k8s.*` | `syscall` (container plugin) | `container.id`, `container.image.repository`, `.tag`, `.digest`, `container.privileged`, `k8s.ns.name`, `k8s.pod.name`, `k8s.pod.label[key]` |
| `ka.*`, `jevt.*`, `json.*` | `k8s_audit` | API-server audit: `ka.verb`, `ka.user.name`, `ka.target.*`, `ka.req.*`, `ka.uri.param[key]` |
| `ct.*`, `s3.*`, `ec2.*`, `ecr.*`, `iam.*` | `awscloudtrail` | CloudTrail events (no `aws.*` field: those exist only for the refused `aws_cloudtrail`) |
| `gcp.*`, `okta.*`, `github.*`, `guardduty.*`, `entra.*`, `azure.*` | `gcp_auditlog`, `okta`, `github`, `guardduty`, `azure_entra`, `azure_platformlogs` | Agentless sources; `json.*` and `jevt.*` on each |

A field the `source` does not serve is an error, except under `azure_platformlogs` and in an
`awscloudtrail` output, where it is a warning (§4). The catalogue per source comes from
Sysdig's field reference and its Falco Reference Library; the tenant's own list is
`GET /api/settings/falco/filters?eventSource=<source>`. A `windows` rule is checked by
Sysdig's Windows agent on create.

Gotchas: `proc.name` is truncated to 16 characters — match long names on `proc.exepath`.
`proc.aname` without an index matches *any* ancestor. `container` (the macro) is
`container.id != host`; host processes carry `container.id = host`. Container and
Kubernetes metadata can lag behind the first events of a new container.

---

## 6. Macros and lists — reuse and expansion

Falco macros and lists are **global** to a tenant's ruleset: two rules defining the same
name would overwrite each other. So opentide makes block `macros` and `lists` private to
the rule and writes them into what it sends:

- **Lists** expand as text, as Falco's loader does: every delimited occurrence of the name
  becomes its comma-joined items — **including occurrences inside quoted strings**. Give
  block lists distinctive names (`allowed_debug_images`, not `images`).
- A list item naming an *earlier* block list is flattened into it; a list naming itself
  keeps its name as a literal (`sysdig_list_self_reference`, a warning).
- **Macros** become `(<expanded condition>)` wherever their bare name stands as a check.
  A macro sees only the block macros defined before it.
- **Names the block does not define are sent as written** and resolve on the tenant
  (Sysdig-managed macros, Falco defaults such as `spawned_process`, `shell_procs`,
  `container_entrypoint`, `shell_binaries`).

Use a block macro for an exclusion hook (`user_known_<behaviour>`) or a fragment reused
inside the same rule. Reference default and Sysdig macros instead of re-implementing them,
but remember a tenant can redefine them.

---

## 7. Exceptions discipline

Exceptions keep the condition readable and are what Sysdig tooling tunes. Two shapes:

```yaml
exceptions:
- name: build_namespaces          # single field: comps default `in`
  fields: k8s.ns.name
  values: [ci, builds]
- name: known_shell_parents       # tuple: comps default `=` per field
  fields: [proc.pname, container.image.repository]
  comps: ['=', startswith]
  values:
  - [kubectl, registry.example.com/ops/]
```

Falco appends `and not ((f1 cmp v1 and f2 cmp v2) or …)`. Rules:

- One exception per *reason*, named for it; unique names (Falco warns on duplicates).
- Prefer tuples that pin the actor **and** the context (process + image, user +
  namespace) over a single broad field.
- `startswith` on an image repository needs the trailing `/`; a bare registry host
  excludes every image in it.
- Record ticket, owner and review date in the detection rule's description — the block
  has no field for them.

---

## 8. Tuning an existing rule

```yaml
configurations:
  sysdig:
    schema: platform::sysdig::1.1
    status: PRODUCTION
    append_to_rule: Terminal shell in container
    condition: and not proc.pname in (ci_runners)
    lists:
    - name: ci_runners
      items: [gitlab-runner, buildkite-agent]
```

- The condition is appended to the tuned rule's, so it starts with `and` (an `or …`
  append widens the rule and can lose its event-type scoping).
- Do not set `output`, `priority`, `policies`, `source` or `name`.
- The tuned rule must exist on every target tenant. `falco_unknown_rule` is an error when a
  committed snapshot lacks it, and a warning without a snapshot when it is not a Falco default.
- Prefer a tuning over copying a vendor rule: the copy forks and stops receiving fixes.

---

## 9. Priority and output

- Leave `priority` unset and let `response.alert_severity` derive it, unless Falco's
  priority must differ from the opentide severity. Allowed: EMERGENCY, ALERT, CRITICAL,
  ERROR, WARNING, NOTICE, INFORMATIONAL (or INFO), DEBUG.
- Write `output` for any non-default source, and for every rule an analyst will triage.
  Falco's style: a short sentence, `|`, then `snake_case=%field` pairs — user, process,
  parent, command line, terminal, container and image (or the source's actor, verb and
  target).
- Every `%field` must exist for the `source` (`falco_output_syntax`,
  `falco_unknown_field`). Sysdig refuses an unknown output field with `invalid formatting
  token`, except for `awscloudtrail` and `azure_platformlogs`, which it does not validate.
  Lists and macros are **not** expanded in `output`.

---

## 10. Worked example

```yaml
configurations:
  sysdig:
    enabled: true
    schema: platform::sysdig::1.1
    status: STAGING
    condition: >
      open_write
      and container
      and fd.directory in (watched_bin_dirs)
      and not proc.name in (image_build_tools)
    output: >
      Write below a binary directory in a container |
      user=%user.name process=%proc.name file=%fd.name parent=%proc.pname
      command=%proc.cmdline container_id=%container.id
      image=%container.image.repository
    exceptions:
    - name: ci_build_images
      fields: [container.image.repository, proc.name]
      comps: [startswith, '=']
      values:
      - [registry.example.com/ci/, make]
    lists:
    - name: watched_bin_dirs
      items: [/bin, /sbin, /usr/bin, /usr/sbin, /usr/local/bin]
    - name: image_build_tools
      items: [apk, apt, apt-get, dpkg, rpm, yum, dnf, pip, pip3]
    tags: [container, filesystem]
    policies:
    - 101  # opentide runtime detections
```

The condition and output above pass the engine clean. Verify your own with
`opentide validate` and `opentide deploy --dry-run` before review.

---

## 11. Anti-patterns

| Anti-pattern | Fix |
|---|---|
| No `evt.type` scoping, or `evt.type != x` | Positive event types or a scoping macro first |
| Unparenthesised `or` | Parenthesise, or fold into `in (…)` |
| `regex` for a literal | `=`, `startswith`, `endswith`, `contains` |
| `in my_list` without parentheses | `in (my_list)` |
| Generic block list name (`users`) | Distinctive names: list expansion is textual |
| Copying a Sysdig/Falco rule to change one exclusion | `append_to_rule` tuning |
| Overriding output/priority in a tuning | Not allowed; tune the condition or exceptions only |
| Omitting `output` on a plugin source | The deployed output would be the bare rule name |
| Assuming a policy exists, or naming it | Create it in Sysdig Secure first; give its **id** in the block or the tenant's type entry |
| `aws_cloudtrail` as a source | `awscloudtrail`: Sysdig accepts the upstream name and never runs the rule |
| Joining a Sysdig-managed policy | Not possible; use a console-made policy |
| Renaming a deployed rule casually | A rename replaces the rule: new id, hand-made memberships not carried over |
| Reporting `--live` or `opentide query` results for Sysdig | Neither exists — say so |
| `<NA>` comparisons on `ka.*` | `exists` / `not … exists` |
| Operator modifiers (`anyof`, `oneof`, `allof`) | Sysdig refuses them on every source; rewrite with `in (…)` or several checks |
| `ka.verb in create` under `k8s_audit` | `ka.verb in (create)`: Sysdig's `k8s_audit` validator wants the parentheses |

---

## 12. Cross-platform entity alignment

| Concept | Falco (Sysdig) | Defender for Endpoint | CrowdStrike | Elastic (ECS) |
|---|---|---|---|---|
| Host | `evt.hostname` | `DeviceName` | `ComputerName` | `host.name` |
| Container | `container.id`, `container.image.repository` | — | — | `container.id`, `container.image.name` |
| Kubernetes | `k8s.ns.name`, `k8s.pod.name`; audit `ka.target.namespace` | — | — | `orchestrator.namespace` |
| User | `user.name`, `user.uid`, `user.loginuid`; audit `ka.user.name` | `AccountName` | `UserName` | `user.name` |
| Process | `proc.pid` + `proc.pid.ts` (+ `container.id`) | `ProcessUniqueId` | `ContextProcessId_decimal` | `process.entity_id` |
| Executable | `proc.exepath` | `FolderPath` + `FileName` | `ImageFileName` | `process.executable` |
| Hash | none in a Falco condition; use `container.image.digest` for images | `SHA256` | `SHA256HashData` | `process.hash.sha256` |

Correlate at the SIEM/SOAR layer; inside a container the PID is per namespace
(`proc.vpid`), so pair PIDs with `container.id`.

---

## 13. Authoring checklist

- [ ] Block structure resolved from the engine; key is exactly `sysdig`, schema `platform::sysdig::1.1`.
- [ ] New rule vs tuning decided; vendor rules tuned, not copied.
- [ ] `source` set when not `syscall`, one of Sysdig's sources (`awscloudtrail`, not `aws_cloudtrail`); every field belongs to that source.
- [ ] Condition starts with a positive `evt.type` scope (or a macro that has one); `or` parenthesised.
- [ ] No `regex` where a plain operator works; lists used as `in (…)`.
- [ ] Block macros/lists have distinctive names and are defined before use; tenant macros relied on are confirmed.
- [ ] Exceptions are named per reason, scoped by actor and context; justification in the description.
- [ ] `output` written for analysts (and always for plugin sources); `priority` derived unless deliberately set.
- [ ] Target policies given by id (block `policies` or the tenant's entry for the source's type), of the source's type, not Sysdig-managed; the rule name is free on the tenant.
- [ ] No operator modifiers (`oneof`, `anyof`, `allof`); list operators take a parenthesised list under `k8s_audit`; `join`, `concat`, `getopt` only on agents that support them.
- [ ] Snapshot committed and current (`opentide sync sysdig --check`): with it, unknown tenant macros, lists and tuned rules are errors.
- [ ] `opentide validate` and `opentide lint` clean; `opentide deploy --dry-run` body read.
- [ ] Nobody claims live validation or a query run for Sysdig.
