---
name: harfanglab
license: EUPL-1.2
description: HarfangLab orb / EDR detection engineering — Sigma rule authoring in opentide's validated YAML schema (selections array, modifiers, conditional field validation), Sigma checked offline by opentide 1.5.0 under the harfanglab dialect (the closed catalogue of 3 products, 55 product and category pairs, 740 fields and 21 modifiers, the sigma_* codes, validate query --platform harfanglab --file x.sigma), RHQL hunt query language, YARA file/memory scanning (opentide structure with imports, meta.context, auto-routing), maturity/confidence/action lifecycle, exclusion discipline, and SIEM ingestion patterns. Distilled from the opentide HarfangLab sub-schema, the Sigma specification 2.1.0 and SigmaHQ. Use for harfanglab-keyed configurations in opentide detection rules.
---

# HarfangLab orb (EDR) — content authoring

This skill encodes operational context for content authoring against HarfangLab's EDR product (orb). HarfangLab is a French EDR vendor with strong Sigma support; rule authoring blends Sigma packs (vendor-curated and customer-authored) with the platform's native query language (RHQL — Realtime Hunting Query Language) for hunting.

---

## 1. Surface identification

| Surface | Purpose | Authoring expression |
|---|---|---|
| **Sigma rules** | Behavioural detection rule packs | Sigma YAML (HarfangLab tooling translates internally); in opentide, the `sigma` block, checked offline against HarfangLab's catalogue (§2) |
| **Custom detection rules** | Customer-authored behavioural rules | Sigma YAML, optionally with RHQL extensions |
| **RHQL hunting** | Ad-hoc hunting queries | RHQL |
| **YARA rules** | File / memory pattern matching | Standard YARA, checked offline as YARA-X 1.x compiles it (§4) |
| **Whitelists** | Exclusions for known-good behaviour | Path / hash / signer / process |
| **Threat Intel** | IOC ingestion | STIX / CSV / API |

The primary detection-authoring surface is **Sigma**. HarfangLab's posture leans heavily on the open Sigma standard, which is a significant differentiator from most other EDR vendors.

---

## 2. Sigma rules — CoreTide schema format

HarfangLab consumes Sigma-based detection rules. In opentide, these are authored using the **CoreTide HarfangLab sub-schema** — an improved, fully validated YAML format that deviates from standard Sigma in key ways.

### CoreTide vs standard Sigma — key differences

| Aspect | Standard Sigma | CoreTide HarfangLab schema |
|---|---|---|
| Detection block | Named YAML maps (`detection: selection: ...`) | `selections` array of `{name, field, modifiers, value}` objects |
| Field validation | None — any string accepted | **Conditional enums** — fields validated per product+category |
| Modifiers | Pipe syntax (`Image\|endswith`) | `modifiers` array on each selection object |
| Maturity | `status` (experimental/test/stable) | `maturity` (Experimental/Testing/Stable) + `confidence` (Weak/Moderate/Strong) |
| Action | `level` (informational/low/medium/high/critical) | `action` (Alert / Alert & Block / Alert, Block & Quarantine) |
| Schema version | None | `schema: platform::harfanglab::1.0` |

### CoreTide Sigma rule structure

```yaml
harfanglab:
  schema: platform::harfanglab::1.0
  status: PRODUCTION
  maturity: Stable
  confidence: Strong
  action: Alert
  tags:
    - attack.execution
    - attack.t1059.001

  sigma:
    logsource:
      product: windows
      category: process_creation
    selections:
      - name: ProcessMatch
        field: Image
        modifiers:
          - endswith
        value:
          - '\powershell.exe'
          - '\pwsh.exe'
      - name: CommandLineMatch
        field: CommandLine
        modifiers:
          - contains
        value:
          - '-EncodedCommand'
          - '-enc '
      - name: FilterLegitimate
        field: ParentImage
        modifiers:
          - endswith
        value:
          - '\ccmexec.exe'
    condition: (ProcessMatch and CommandLineMatch) and not FilterLegitimate
    false_positives:
      - Legitimate enterprise software-deployment tooling
```

### Maturity / confidence / action lifecycle

| Field | Values | Maps to |
|---|---|---|
| `maturity` | Experimental → Testing → Stable | HarfangLab `hl_status` |
| `confidence` | Weak → Moderate → Strong | HarfangLab `rule_confidence_override` |
| `action` | Alert / Alert & Block / Alert, Block & Quarantine | HarfangLab `global_state` |

**Rule**: New rules start at `maturity: Experimental`, `confidence: Weak`, `action: Alert`. Promote only after production validation.

### Modifier catalogue (21 modifiers)

| Modifier | Purpose | Example |
|---|---|---|
| `contains` | Substring match | `CommandLine` contains `-enc` |
| `startswith` | Prefix match | `Image` starts with `C:\Windows\` |
| `endswith` | Suffix match | `Image` ends with `\powershell.exe` |
| `re` | Regular expression | `CommandLine` matches regex pattern |
| `cased` | Case-sensitive (default is case-insensitive) | Exact case match |
| `all` | All values must match (AND instead of default OR) | All strings present |
| `cidr` | CIDR IP range match | `DestinationIp` in `10.0.0.0/8` |
| `base64` | Base64-encode value before matching | Detect encoded strings |
| `base64offset` | Base64 with all 3 offset variants | Catch any alignment |
| `wide` | UTF-16LE encoding (alias for `utf16le`) | Wide string matching |
| `utf16` / `utf16le` / `utf16be` | Unicode encoding variants | Encoded string detection |
| `windash` | Windows dash variants (`-`, `/`, `–`, `—`, `―`) | Catch all dash styles |
| `exists` | Check field existence (value: true/false) | Field presence check |
| `fieldref` | Reference another field's value | Cross-field comparison |
| `expand` | Expand placeholder values | Pipeline integration |
| `gt` / `gte` / `lt` / `lte` | Numeric comparisons | Threshold detection |

These 21 are HarfangLab's list, as its console documents them. The list is closed for warnings, not for errors: a modifier the Sigma specification 2.1.0 has outside it (`neq`, the regex flags `i`, `m`, `s`, and the time parts `minute`, `hour`, `day`, `week`, `month`, `year`) is the warning `sigma_modifier_unsupported`, and a word in neither is the error `sigma_unknown_modifier`. HarfangLab publishes no list, so a warning on a modifier you chose on purpose means "test it on a tenant", not "it fails".

### Sigma is checked offline (opentide 1.5.0)

opentide 1.5.0 checks a `sigma` block with a Sigma engine: the language `sigma` ([sigma-1.0](https://github.com/opentidehq/specifications/blob/main/specs/languages/sigma-1.0.md), the Sigma specification 2.1.0, with pySigma as the conformance reference), under HarfangLab's **dialect** (`harfanglab`, [harfanglab-1.0](https://github.com/opentidehq/specifications/blob/main/specs/platforms/harfanglab-1.0.md#sigma-language-and-dialect)). No tenant, no credentials, no network. `--live` still reports `supported: false`. opentide never converts a rule to a backend query and never says whether a rule matches events: matching is HarfangLab's, and a rule is deployed as assembled. A file is checked alone: `related`, `correlation.rules` and `filter.rules` name other files' rules, so none is resolved.

On 1.4.x and earlier the engine is absent: only `harfanglab_sigma_condition` and `harfanglab_sigma_modifier` exist (see "What changed since 1.4.x" below), and nothing checks fields or log sources.

**What the engine reads.** Not the block's keys but the Sigma document deploy assembles from them, with each finding mapped back to the block field it is about:

| Document | From |
|---|---|
| `title`, `id`, `author`, `level` | the rule's `name`, `metadata.uuid`, `metadata.author`, and `response.alert_severity` (`Informational` → `informational` … `Critical` → `critical`; missing → `medium`) |
| `tags`, `falsepositives` | `tags`, `sigma.false_positives` |
| `logsource` | `sigma.logsource.product` and `sigma.logsource.category` |
| `detection.<name>` | every `selections` entry with that `name`, **merged into one map** of `field\|modifier\|modifier: value`; the modifiers keep the order written |
| `detection.condition` | `sigma.condition` |

Consequences for how you write a block:

- A selection is **one AND map**: every field of it must match. A selection is not an OR of maps. Test several fields of one selection by writing several entries with the same `name`; get an OR from a list `value` (a list is OR, or AND with the `all` modifier) or from combining names in `condition`.
- The same `field` with the same `modifiers` twice under one `name` is `sigma_duplicate_key` (an error): the merged map holds the key once and a YAML reader would keep only the last, so a test is silently lost. The same field with *different* modifiers is two keys and fine.
- Names are case-sensitive. `Image` is a field, `image` is not (`Imphash` is, `imphash` is not).

**Two dialects.** `harfanglab` (every `sigma` block, and everything run with `--platform harfanglab`) consults HarfangLab's closed catalogue, and every departure from it is a **warning**, never an error: HarfangLab publishes no Sigma reference, so the catalogue is a transcription of its console documentation and a field it adds later is a warning until opentide follows. `standard` (a `.sigma` file with no `--platform`, a Sigma YAML document an editor reads as Sigma) advises from the SigmaHQ taxonomy with **hints only**: a log source or field of your own is never a finding. A severity is an **error** when pySigma would refuse the rule or the YAML is broken, a **warning** when the dialect's catalogue says no or the form loads and does not do what it seems, a **hint** when it is advice. `validate` fails on errors; a warning fails only under `--strict`; a hint never fails, `--strict` included.

**Running it**

```bash
# Every offline query check of the repository, Sigma blocks included (JSON: the `queries` check)
opentide validate
opentide validate query --platform harfanglab

# One Sigma file under the HarfangLab dialect (a .sigma file, or a .yml / .yaml that reads as Sigma)
opentide validate query --platform harfanglab --file x.sigma
opentide validate query --platform harfanglab --file rules/whoami.yml --strict

# The same file under the standard dialect (SigmaHQ taxonomy, hints)
opentide validate query --file x.sigma
opentide lint --file x.sigma

# Explain a code
opentide explain sigma_unknown_field
```

`--platform harfanglab` is what selects the HarfangLab dialect and what lets `.yml` and `.yaml` through: those suffixes are Tide's everywhere else, so a YAML file is read as Sigma only when it reads as Sigma (a top-level `detection` and `logsource`, or `correlation`, or `filter`) and names no Tide schema. A `.sigma` file is always Sigma. Another platform refuses a Sigma file (`--platform sentinel` checks KQL). Over MCP, `validate_query` takes `platform: harfanglab` and `language: sigma` (or a Sigma text with no language; HarfangLab's default is still `yara`). In the editor, a `.sigma` file, the language id `sigma`, and a YAML document that is no Tide object and has `detection` and `logsource` (or `correlation`, or `filter`) are Sigma, with diagnostics, hover and completion; a Tide rule's `sigma` block gets the diagnostics on its own fields. Without `--platform`, `--queries warn` reports an error as a warning and `--strict` fails on warnings.

**The codes**

Severities are the `harfanglab` dialect's, as `opentide validate` and `lint` report them. All 17 `sigma_*` codes have a page: `opentide explain <code>`.

| Code | Severity | Reported on (block field) | Meaning and fix |
|---|---|---|---|
| `sigma_unknown_identifier` | **error** | `sigma.condition` | The condition names a selection no entry defines (`selection and not filter` with no `filter`). Define a selection with that `name`, or correct the name (case matters; read the `did you mean` hint first). HarfangLab refuses such a rule at deploy |
| `sigma_pattern_matches_none` | **error** | `sigma.condition` | A `1 of`, `any of` or `all of` pattern, or `them`, matches no selection (`1 of filter_*` with none named `filter_…`). A `*` spans names; a name starting with `_` is matched only by a pattern that starts with `_` |
| `sigma_unknown_modifier` | **error** | `sigma.selections[i].modifiers[j]` | A word the Sigma specification does not define (`contians`). It is no typo-tolerant modifier: it would deploy as part of the field name and the selection would test nothing. Write the specification's modifier |
| `sigma_modifier_unsupported` | warning | `sigma.selections[i].modifiers[j]` | The specification has the modifier and HarfangLab's list of 21 lacks it: `neq`, the regex flags `i`, `m`, `s`, and the time parts `minute`, `hour`, `day`, `week`, `month`, `year`. Rewrite without it (negate with a `filter` selection and `not` in `condition`) or confirm on a test tenant before relying on it |
| `sigma_unknown_logsource` | warning | `sigma.logsource.product` or `.category` | HarfangLab needs a `product` (`windows`, `linux`, `macos`) **and** a `category` that product has. `windows` with `dns` is wrong: the category is `dns_query`. A `service` is not part of the catalogue and is not checked |
| `sigma_unknown_field` | warning | `sigma.selections[i].field` | The field is not one of that (product, category) pair's fields, with the nearest name suggested. Fields belong to the pair alone: a name valid for `file_create` is not valid for `file_write` unless the pair lists it, and names are case-sensitive (`md5`, `sha1`, `sha256` are lower case in `process_creation`) |
| `sigma_duplicate_key` | **error** | `sigma.selections[i].field` (the second entry) | The same field with the same modifiers twice under one `name`. Merge the values into one list, or give one entry another modifier or `name` |
| `sigma_modifier_combination` | error; warning for a bare encoding and `all` on one value | `modifiers[j]`, or the `value` | `re` is the first modifier and `cidr` too; a flag (`i`, `m`, `s`) needs `re` before it; `exists` takes a boolean; `lt`, `lte`, `gt`, `gte` take an unquoted number (`'5'` is a string); `fieldref` and `re` take a string; `base64` and `base64offset` take a string with no wildcard and never follow `contains`. Warnings: `utf16`, `utf16le`, `utf16be` or `wide` with no `base64` or `base64offset`, and `all` on a single value |
| `sigma_invalid_regex` | error; warning for constructs outside the appendix | `sigma.selections[i].value` | A `re` value RE2 refuses (back-reference, look-around, an unclosed group). An inline `(?i)` and a lazy `.*?` are warnings |
| `sigma_invalid_cidr` | **error** | `sigma.selections[i].value` | A `cidr` value that is no IPv4 or IPv6 network (`10.0.0.300/8`) |
| `sigma_parse_error` | **error** | `sigma.condition` (a condition) | The condition does not parse: an empty condition, an unbalanced parenthesis, a dangling `and`, two operands in a row, **upper-case `AND`** (keywords are lower case), `2 of` (only `1 of`, `any of`, `all of`). Once per document: no other check runs until it is fixed |
| `sigma_aggregation` | warning | `sigma.condition` | A Sigma 1 aggregation (`selection \| count() > 5`, `near`) was removed in Sigma 2. HarfangLab's support is not published, so it is a warning; the standard dialect makes it an error. Prefer a plain condition |
| `sigma_unused_identifier` | warning | `sigma.selections[i].name` (the first entry of that name) | A selection no condition reaches: not named, not matched by a pattern, not covered by `them`. Use it or delete it. A name starting with `_` is exempt |
| `sigma_all_of_them` | hint | `sigma.condition` | `all of them` stops a later `filter` selection from being added. Use `all of selection_*` |
| `sigma_attribute_type` | error; warning for a `YYYY/M/D` date and, under `harfanglab`, a tag with no namespace | `tags`, or the rule field it comes from | A value of the wrong type or outside its enum (`level`, `status`, an `id` that is no UUID). Rarely from a block, which sets those from the rule |
| `sigma_missing_attribute` | error | `sigma`, or the rule field | A required key is missing (`title`, `logsource`, `detection.condition`, a search identifier). A block assembles these from the rule, so it surfaces for standalone files |
| `sigma_unknown_attribute` | hint | (standalone files) | A top-level key the specification does not define; custom attributes are allowed |

The first six are the ones a block hits in practice; a diagnostic on text deploy writes itself (the title, the id, the author, the level) lands on the rule field it comes from, or on `sigma` when none applies.

**What changed since 1.4.x** (so an old note or a CI log still reads): `harfanglab_sigma_condition` (an error, schema check) became `sigma_unknown_identifier` or `sigma_pattern_matches_none`, still an error at `condition`; `harfanglab_sigma_modifier` (a warning) became `sigma_unknown_modifier`, now an **error** for a word outside the specification, and `sigma_modifier_unsupported`, a warning for `neq`, `i`, `m`, `s` and the time modifiers, which used to pass. Both moved from `validate`'s `schema` check to its `queries` check, so JSON reports them under `queries` and `--queries warn` demotes them. `opentide explain harfanglab_sigma_condition` and `harfanglab_sigma_modifier` no longer find a page on 1.5.0.

**How to write a block that passes cleanly**

- Pick a `product` and a `category` first, then take every `field` from that pair's fields (the catalogue below). The fields of a category are not the fields of a neighbour: the file categories (`file_create`, `file_write`, `file_read`, `file_remove`, `file_rename`, `file_shadowcopy`, `file_download`) have `Path`, `TargetFilename`, `FileName` and `FileDriveType` but no `Image`, and `process_creation` takes `Image` and `ParentImage` and has the hashes as `md5`, `sha1`, `sha256`.
- Give every selection a `name` and write each name in `condition` exactly as it is spelled there. `1 of`, `all of` and `any of` take `*` (and `them`); keywords are lower case.
- Write each modifier as its own entry of the `modifiers` array, lower case. A chained entry such as `contains|all` is read as two modifiers and passes; two entries (`contains`, `all`) is the form opentide's own fixtures use.
- Use a number where a modifier compares (`EventID` with `lt: 5`, not `'5'`), and a boolean for `exists`.
- Run `opentide validate query --platform harfanglab` and read the warnings before deploy. A `--strict` run fails on them.

```yaml
      sigma:
        logsource:
          product: windows
          category: process_creation
        selections:
          - name: selection
            field: Image
            modifiers: [endswith]
            value: '\whoami.exe'
          - name: selection
            field: ParentImage
            modifiers: [endswith]
            value: '\cmd.exe'
          - name: filter
            field: User
            value: SYSTEM
        condition: selection and not filter   # one map: Image AND ParentImage, and not User
```

```yaml
        condition: selection and not filter_main   # no selection named filter_main: sigma_unknown_identifier (error)
```

### Logsource category catalogue

Fields available for each selection depend on the `product` + `category` combination, and the combination is closed: a `product` and a `category` are required, a category belongs to a product, and each of the **55 pairs** has its own fields (**740 field entries** in all; names are case-sensitive). The Sigma engine checks this offline (§2): a pair or a field outside the catalogue is the warning `sigma_unknown_logsource` or `sigma_unknown_field`, never an error, because the catalogue is HarfangLab's console documentation transcribed (opentidehq/coretide's `HarfangLab.yaml`) and a field HarfangLab adds later is a warning until opentide follows. The full field tables are in the [harfanglab-1.0 spec](https://github.com/opentidehq/specifications/blob/main/specs/platforms/harfanglab-1.0.md#sigma-catalogue); opentide's own catalogue (`data/catalogs/sigma/harfanglab.toml`) also carries HarfangLab's description of each field. An editor reads a bare `.sigma` file under the standard dialect, so HarfangLab's fields are checked on a Tide rule's `sigma` block and by `validate query --platform harfanglab`, not on an open `.sigma` file. A few to start from:

| Pair | Fields (a selection of them) |
|---|---|
| `windows` / `process_creation` | `Image`, `CommandLine`, `ParentImage`, `ParentCommandLine`, `GrandparentImage`, `User`, `UserSID`, `IntegrityLevel`, `OriginalFileName`, `Company`, `Product`, `Imphash`, `md5`, `sha1`, `sha256`, `Signed`, `Signature`, `Ancestors` |
| `windows` / `network_connection` | `DestinationIp`, `DestinationPort`, `DestinationHostname`, `DestinationNames`, `SourceIp`, `SourcePort`, `Initiated`, `Protocol`, `Image`, `User` |
| `windows` / `file_create`, `file_write`, `file_read`, `file_remove` | `Path`, `TargetFilename`, `FileName`, `FileDriveType` (`file_write` adds `FirstBytes`); no `Image` |
| `windows` / `registry_event` | `TargetObject`, `Details`, `PreviousDetails`, `EventType`, `Image`, `ValueType`, `NewName`, `HivePath` |
| `windows` / `dns_query` | `QueryName`, `QueryType`, `QueryStatus`, `QueryResults`, `IpAddresses`, `Image`, `User` |
| `windows` / `powershell_event` | `ScriptBlockText`, `PowershellCommand`, `PowershellScriptPath`, `Path`, `Md5`, `Sha1`, `Sha256` |
| `linux` / `process_creation` | `Image`, `CommandLine`, `CurrentDirectory`, `ParentImage`, `ParentCommandLine`, `User`, `RealUsername`, `EffectiveUsername`, `md5`, `sha1`, `sha256`, `Ancestors`, `MemfdName` |

**Windows** (37 categories):

| Category group | Categories |
|---|---|
| **Process** | `process_creation`, `process_access`, `process_duplicate_handle`, `process_tampered` |
| **Network** | `network_connection`, `network_dpi`, `network_close` |
| **File** | `file_create`, `file_read`, `file_write`, `file_rename`, `file_remove`, `file_shadowcopy`, `file_download` |
| **Registry** | `registry_event` |
| **Driver/Module** | `driver_load`, `library_event` |
| **Injection** | `remote_thread`, `injected_thread`, `raw_device_access`, `etwti_ntallocatevirtualmemory` |
| **Named pipes** | `named_pipe_creation`, `named_pipe_connection` |
| **PowerShell** | `powershell_event` |
| **AMSI** | `amsi_scan` |
| **Auth** | `login_event`, `logout_event` |
| **DNS** | `dns_query` |
| **URL** | `url_request` |
| **Account** | `user`, `group` |
| **System** | `service`, `scheduled_task`, `eventlog` |
| **Win32k** | `win32k_getasynckeystate`, `win32k_registerrawinputdevices`, `win32k_setwindowshookex` |

**Linux** (12 categories): `process_creation`, `process_ptrace`, `bpf_event`, `library_event`, `filesystem_event`, `network_connection`, `network_listen`, `network_rawsocket`, `login_event`, `logout_event`, `url_request`, `dns_query`

**macOS** (6 categories): `process_creation`, `library_event`, `filesystem_event`, `network_connection`, `login_event`, `logout_event`

### Sigma → CoreTide translation guide

When converting a standard SigmaHQ rule to CoreTide format:

1. **`logsource`** → keep `product` and `category`, drop `service` (not used in CoreTide schema, and not checked). HarfangLab needs both a `product` (`windows`, `linux`, `macos`) and a `category` of that product: a SigmaHQ rule with only a `service` has no category to keep, so choose the category whose fields carry what the rule tests (`eventlog` has `LogName`, `EventID` and `Provider`, for example)
2. **`detection` blocks** → convert each named block to `selections` array items with `name`, `field`, `modifiers`, `value`
3. **Pipe modifiers** (`Image|endswith`) → split into `field: Image` + `modifiers: [endswith]`
4. **Multiple fields in one block** → one entry per field, all with the block's `name` (entries with one `name` merge into one AND map, as the block's keys did)
5. **`condition`** → keep the boolean expression, reference selection `name` values; an upper-case `AND` or a Sigma 1 aggregation (`| count() > 5`) does not survive
6. **`level`** → `response.alert_severity` (the Sigma `level` of the deployed document is generated from it: informational, low, medium, high, critical); `action` is a separate decision about blocking, not a restatement of `level`
7. **`status`** → map to `maturity` (experimental → Experimental, test → Testing, stable → Stable)
8. **`falsepositives`** → `false_positives` array
9. **`tags`** → keep ATT&CK format (`attack.t1059.001`), validated by regex pattern
10. **Check the result** → `opentide validate query --platform harfanglab --file <rule>.yml` on the SigmaHQ rule itself lists, before you convert, each field HarfangLab's category lacks (`sigma_unknown_field`) and each modifier it does not run (`sigma_modifier_unsupported`); run `opentide validate query --platform harfanglab` on the converted block afterwards. A SigmaHQ field absent from the category is a rule to re-think, not a name to rename: it may exist under another category

---

## 3. RHQL — Realtime Hunting Query Language

RHQL is HarfangLab's native query DSL for hunting. Field-comparison + boolean composition, with pipeline operators reminiscent of SPL/KQL hybrids.

### Idiomatic patterns

```
process.image.path matches ".*\\powershell\\.exe$"
    and process.command_line contains "-EncodedCommand"
| group by host.name
```

| RHQL construct | Notes |
|---|---|
| `field == value` | Equality |
| `field matches "<regex>"` | Regex |
| `field contains "value"` | Substring |
| `field in ["a", "b"]` | Multi-value |
| `and`, `or`, `not` | Boolean (parenthesise mixes) |
| `| group by`, `| count`, `| sort` | Pipeline aggregation |

Confirm exact syntax against vendor documentation before authoring — RHQL evolves between versions.

### Worked RHQL patterns

**Encoded PowerShell execution:**
```
process.image.path matches ".*\\\\powershell\\.exe$"
    and process.command_line contains "-EncodedCommand"
    and not process.parent.image.path matches ".*\\\\ccmexec\\.exe$"
| group by host.name, process.user
```

**LSASS access (credential dumping):**
```
process.target.image.path matches ".*\\\\lsass\\.exe$"
    and process.access.granted_access contains "0x1010"
    and not process.image.path matches ".*\\\\(MsMpEng|csrss|svchost)\\.exe$"
```

**Suspicious service creation:**
```
event.type == "service_creation"
    and (service.image_path contains "cmd.exe"
        or service.image_path contains "powershell.exe")
| group by host.name, service.name
```

**DNS to suspicious TLD:**
```
dns.query matches ".*\\.(top|xyz|tk|ml|ga|cf|buzz)$"
    and not dns.query in ["known-good.xyz"]
| group by host.name, dns.query
| count
| sort -count
```

---

## 4. YARA — CoreTide schema format

HarfangLab supports YARA rules for file and memory scanning. In CoreTide, YARA rules use a structured YAML format (mutually exclusive with Sigma — a rule is either Sigma OR YARA).

### CoreTide YARA rule structure

```yaml
harfanglab:
  schema: platform::harfanglab::1.0
  status: PRODUCTION
  maturity: Stable
  confidence: Strong
  action: Alert
  tags:
    - attack.execution
    - attack.t1059.001

  yara:
    imports:
      - pe
      - math
    meta:
      context:
        - file
        - memory
      os: Windows
      arch:
        - x64
      score: High
    strings: |
      $mz = "MZ"
      $suspicious_api = "VirtualAlloc" ascii wide
      $shellcode_pattern = { 48 83 EC 28 48 8B 05 }
    condition: |
      $mz at 0 and ($suspicious_api or $shellcode_pattern) and
      math.entropy(0, filesize) > 7.0
```

This is the decomposed form, which deploy assembles into one YARA rule. The alternative is `yara.signature`, a whole YARA text (imports, one or more rules) sent verbatim; a block uses one form, never both (`harfanglab_yara_form`).

### YARA imports (available modules)

| Module | Purpose | Key functions |
|---|---|---|
| `pe` | Windows PE analysis | `pe.machine`, `pe.imports()`, `pe.exports()`, `pe.entry_point`, `pe.rich_signature`, `pe.number_of_sections` |
| `dotnet` | .NET assembly analysis | `dotnet.is_dotnet`, `dotnet.module_name`, `dotnet.number_of_streams` |
| `elf` | Linux ELF analysis | `elf.type`, `elf.machine`, `elf.entry_point` (⚠️ performance impact) |
| `hash` | Cryptographic hashing | `hash.md5()`, `hash.sha256()`, `hash.crc32()` |
| `math` | Mathematical functions | `math.entropy()`, `math.mean()`, `math.serial_correlation()` |
| `time` | Timestamp comparison | `time.now()` |
| `string` | String manipulation | `string.to_int()`, `string.length()` |
| `macho` | macOS Mach-O analysis | `macho.file_type`, `macho.has_entitlement()` |

opentide checks the signature offline as YARA-X 1.x compiles it, under the engine's HarfangLab profile: what YARA-X refuses is an error, and so is syntax only YARA-X has (`with`, digit separators, `.len()`, the 64-bit and float readers such as `uint64`, `(?` regexp groups; `yara_x_only_syntax`) until HarfangLab is confirmed to take it.

- **Known modules** are YARA-X's default modules less `vt`: `console`, `crx`, `cuckoo`, `dex`, `dotnet`, `elf`, `hash`, `lnk`, `macho`, `math`, `pe`, `string`, `time`, `zip`. `import "magic"` (not a YARA-X default) and `import "vt"` (VirusTotal's own scan metadata) are `yara_unknown_module` errors; in `imports`, an unknown module is `harfanglab_yara_import`.
- **Confirmed on HarfangLab** are `pe`, `elf`, `math`, `hash`, `time`. Any other known module — `dotnet`, `string` and `macho` above, `crx` and `zip` too — is the warning `yara_module_unconfirmed` (`opentide lint`).
- **Module booleans** (`pe.is_dll()`, `dotnet.is_dotnet`, `lnk.is_lnk`) are tested alone or with `not`. `== 1` is a warning; an ordering (`> 0`), `!=` or arithmetic on one is a `yara_type` error.

### Scan context and auto-routing

| `meta.context` | Description | Auto-routing |
|---|---|---|
| `process` | Scan process memory and executable images | — |
| `thread` | Scan thread context and memory regions | — |
| `memory` | Scan raw memory regions and buffers | — |
| `file` | Scan files on disk | Auto-routes: `file.pe` (Windows), `file.macho` (macOS), `file.elf` (Linux) |

### YARA authoring discipline

- **`meta.context`** must be set — determines where the rule scans.
- **`meta.os`** must be set — determines file context routing. It is `Windows`, `MacOS` or `Linux`, or a list of them, each once (`os: [Windows, Linux]`). Deploy writes a list as the meta `os` joined with commas (`os = "Windows,Linux"`), and a `file` in `meta.context` as each system's file context in that order (`file.pe,file.elf`). An empty list, or one that names a system twice, fails `opentide validate` and the deploy (`harfanglab_yara_os`).
- **Anchor strings** with `at` / `in` where possible to reduce scan scope.
- **Avoid pure-string YARA** against high-volume telemetry — performance cost is real.
- **Use modules** (`pe`, `math`) for structural checks rather than brute-force string matching.
- **`imports`** must list every module referenced in `condition`.
- **The YARA rule's name comes from the detection rule's `name`.** Deploy lowercases it and turns every character but an ASCII letter, digit or `_` into `_` (`rule_` before a leading digit). A name with a non-ASCII character (`é`), one over 128 characters, or one that derives a YARA keyword fails `opentide validate` (`harfanglab_yara_rule_name`): write the name in ASCII. Two enabled rules whose names differ only in case or punctuation (`a b`, `a-b`) derive one YARA name, which YARA refuses twice: `validate`, `deploy --dry-run` and `deploy` fail both with `compile_failed` until one is renamed. A whole-text `signature` carries its own rule names and is not counted.
- **`score`** auto-derives from `alert_severity` (then 50) but can be overridden, with a severity word (Informational=10, Low=30, Medium=50, High=70, Critical=90) or a number from 0 to 100, written as it is (`score: 85`). A number outside 0 to 100 fails `opentide validate` and the deploy (`harfanglab_yara_score`).
- **`strings`** is optional: a rule whose `condition` uses only modules (`pe.is_dll() and pe.number_of_sections > 8`) leaves it out, and deploy writes no `strings:` section.

---

## 5. Whitelists / exclusions

| Type | Scope |
|---|---|
| Path | Directory / executable allow |
| Hash | SHA256 allow |
| Signer | Certificate-based trust |
| Process | Allow specific executable interactions |
| Network | IP / domain / subnet allow |

Same discipline as other EDR platforms: tightest scope, audit metadata (ticket, owner, expiry), quarterly review.

Document **expected whitelist patterns** in the Sigma rule's `falsepositives` block so SOC engineers can manage allow-lists without retuning rules.

---

## 6. Sensor capability boundaries

| Capability | Windows | macOS | Linux |
|---|---|---|---|
| Process / file / network telemetry | Full | Full | Full |
| Registry | Full | n/a | n/a |
| DNS | Full | Full | Per kernel module |
| Memory protection | Full | Limited | Limited |
| YARA file / memory scanning | Full | Full | Full |
| Driver-level visibility | Full (Windows kernel) | n/a | n/a |

Document gaps in MDR `description` rather than assuming parity. Linux endpoint coverage depends on kernel module / eBPF availability.

---

## 7. SIEM ingestion patterns

> Table/index names are SIEM-specific. Consult your SIEM's HarfangLab integration documentation for exact configurations.

| HFL source | Telemetry type | Ingestion method | Notes |
|---|---|---|---|
| Alerts / Threats | Detection alerts (Sigma, YARA, vendor rules) | Syslog CEF / API polling | Primary alert source |
| Telemetry events | Process, file, network, registry, DNS events | API export or Syslog | Requires appropriate telemetry policy |
| Audit logs | Admin actions, policy changes | API polling | Always available |
| Threat Intelligence | IOC matches | STIX/TAXII feed or API | Requires TI configuration |

### Syslog / CEF forwarding

HarfangLab supports Syslog forwarding in CEF format for alerts. Configure in Administration → Integrations → Syslog.

### API-based ingestion

For richer data (full telemetry events, alert context), use the HarfangLab API. The `/api/data/alert/alert/Alert/` and `/api/data/telemetry/` endpoints provide structured JSON.

---

## 8. Entity identifier alignment

| Concept | HarfangLab | Microsoft Defender | CrowdStrike | SentinelOne |
|---|---|---|---|---|
| Host | `host.name`, `agent.id` | `DeviceId`, `DeviceName` | `aid`, `ComputerName` | `agent.uuid`, `endpoint.name` |
| User | `user.name` | `AccountName`, `AccountUpn` | `UserName` | `user.name` |
| Process | `process.id` (with `process.start_time` for stability) | `ProcessUniqueId` | `ContextProcessId_decimal` | `process.storyline.id` |
| Hash | `process.image.hash.sha256` | `SHA256` | `SHA256HashData` | `tgt.process.image.sha256` |

Cross-platform correlation at the SOAR / SIEM layer.

---

## 9. Mapping into opentide MDR

When HarfangLab content lives in `configurations.harfanglab`:

- **Identify the surface** (Sigma rule / RHQL hunt / YARA / Whitelist).
- **Sigma YAML** carried inline; logsource accuracy verified.
- **MITRE mapping** in `tags` + MDR `description`.
- **Sensor / OS coverage** declared.
- **Expected whitelist patterns** documented in `falsepositives`.
- Coordinate with `opentide-rule` for placement and `detection-engineering` for lifecycle.

### Tenants and deploy

- **One tenant takes both kinds.** The rule block's own key picks the endpoint: a `sigma` block goes to HarfangLab's Sigma rules, a `yara` block to its YARA files, for a create, an update and a delete. A block is one kind, never both (`harfanglab_rule_kind`).
- **The tenant has no `type`.** Do not write `type` under a HarfangLab tenant's `[tenants.setup]`. `opentide validate` refuses a leftover one at its key, and `deploy`, `query` and the SDKs fail the tenant for it.
- **One tenant per manager.** Two tenants on one manager would each deploy every rule, so each YARA file would be posted twice.
- **Changing kind leaves the old rule behind.** A rule whose block moves from `sigma` to `yara` leaves its Sigma rule on the tenant: delete it there.
- **Pull-request staging.** A pull request's `PREVIEW` job creates, updates, disables and deletes here as the production job does. A Sigma rule is addressed by its UUID, so a rerun finds it. HarfangLab gives a YARA file its own id: the job records it in the pull request's inflight id record (`.opentide/inflight/deployment/`), and a rerun without it lists the tenant's YARA files and adopts the one whose `content` carries the meta `id = "<uuid>"` (`harfanglab_rule_adopted`; several are `harfanglab_rule_duplicated`, a failed listing `harfanglab_rule_lookup_failed`, and neither leads to a create). **Closed unmerged:** `opentide deploy retire-staging` deletes the staging copy of a pull request closed without merging, from its inflight id record, after reading the Sigma rule or YARA file of the recorded id in the tenant's source of its kind. A YARA file must carry the meta `id = "<uuid>"`. A file the default branch deploys as the rule's YARA file on a tenant that accepts `RELEASE` is left for production.
- **Deploy reads the block as `validate` does.** A block `validate` refuses (an unknown key, a Sigma selection without `name`, a missing `condition` or `yara.meta.context`, an `arch` written as one string) fails the rule in `deploy` and `deploy --dry-run` with `compile_failed`, naming the key. Run `opentide validate` first.
- **SDK deploys name the kind.** `Connection.deploy` takes `{"kind": "Sigma" | "YARA", "rule": <compiled rule>}`, and `{"kind": ...}` alone for a delete.
- **No live validation.** YARA is checked offline (§4) and so is Sigma (§2, opentide 1.5.0): `opentide validate` fails an undefined selection (`sigma_unknown_identifier`, `sigma_pattern_matches_none`), an unknown modifier and a repeated field before deploy, and warns on a field or log source outside HarfangLab's catalogue. Neither is checked on the tenant: `--live` reports `supported: false`, because HarfangLab has no dry run, so a clean offline run does not prove HarfangLab accepts the rule.

> **Upgrade note (opentide 1.0, platform-harfanglab 1.6).** `[tenants.setup] type` is removed. Delete the key from every HarfangLab tenant. If a manager had two tenants, one for Sigma and one for YARA, keep one of them.

---

## 10. Quality checklist

- [ ] Surface identified (Sigma / RHQL / YARA / Whitelist).
- [ ] CoreTide schema version set (`schema: platform::harfanglab::1.0`).
- [ ] `maturity` / `confidence` / `action` lifecycle fields set deliberately.
- [ ] Sigma `logsource.product` (`windows`, `linux`, `macos`) and `logsource.category` both set, the category one of that product's (`opentide validate` clean of `sigma_unknown_logsource`).
- [ ] Sigma `selections` use the CoreTide array format (`name`, `field`, `modifiers`, `value`).
- [ ] Sigma `field` values are fields of that (product, category) pair, spelt as the catalogue spells them (`opentide lint` clean of `sigma_unknown_field`).
- [ ] Sigma `modifiers` chosen deliberately — avoid loose `contains` on high-volume fields.
- [ ] Sigma `condition` references selection `name` values correctly: same spelling and case, every `1 of` / `all of` pattern matching a selection, keywords in lower case (`opentide validate` clean of `sigma_unknown_identifier`, `sigma_pattern_matches_none` and `sigma_parse_error`).
- [ ] Sigma `modifiers` each a lowercase modifier from HarfangLab's 21, none misspelt (`sigma_unknown_modifier` is an error) and none the specification has that HarfangLab lacks (`sigma_modifier_unsupported`: `neq`, `i`, `m`, `s`, the time parts).
- [ ] No field repeated with the same modifiers under one selection `name` (`sigma_duplicate_key`), and no selection no condition reaches (`sigma_unused_identifier`).
- [ ] `opentide validate query --platform harfanglab` run on the rule and its warnings read, `--strict` where the repository's CI uses it.
- [ ] `false_positives` populated with known FP scenarios.
- [ ] `tags` include ATT&CK technique IDs in Sigma format (`attack.t1059.001`).
- [ ] YARA `meta.context` and `meta.os` set — determines scan scope and routing.
- [ ] YARA `imports` lists every module referenced in `condition`.
- [ ] YARA strings anchored where possible (`at`, `in`) for performance.
- [ ] Sensor / OS coverage declared in MDR description.
- [ ] Whitelists carry audit metadata (ticket, owner, expiry).
- [ ] SIEM ingestion method documented (Syslog CEF / API).
- [ ] No `type` under the HarfangLab tenant's `[tenants.setup]`; one tenant per manager.

---

## Backtest

`opentide backtest` has **no backtest** for `configurations.harfanglab`: its rules are `unsupported` (level `info`), never a count and never "within budget". Sigma and YARA rules run on the agent; there is no queryable history of what they match. Do not estimate or promise an alert rate for these rules; say the rule was not measured. Read the `backtest` skill for how an `unsupported` result differs from `unreachable`. Check the installed engine with `opentide --json info --platform harfanglab` (`backtest.state`).
