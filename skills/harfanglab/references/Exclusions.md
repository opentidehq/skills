# HarfangLab exclusions (opentide 1.6.0)

Mode `inline`, for Sigma rules: in the document deploy sends, each entry is a selection `opentide_exclusion_<name>` (`-` written `_`) and the condition becomes `(<condition>) and not 1 of opentide_exclusion_*`, per tenant. The rule file does not change.

```yaml
configurations:
  harfanglab:
    exclusions:
      - name: build-agent
        reason: The build agent runs encoded PowerShell to sign artefacts.
        owner: soc-platform
        expires: 2027-06-30
        match:
          - {field: AgentHostname, is: build-agent-01}
          - {field: ParentImage, ends_with: '\ci-agent.exe'}
```

- `is`, `contains`, `starts_with`, `ends_with` and `cidr` compile (`Field`, `Field|contains`, `Field|startswith`, `Field|endswith`, `Field|cidr`); Sigma compares without case.
- A `field` belongs to the block's log source (`exclusion_query`). **Name the host with `AgentHostname`: a tenant refuses `Computer`.**
- A `condition` that asks for every selection (`all of them`, or a pattern that takes the added ones) is `exclusion_query`: name the selections instead (`all of selection_*`). `1 of them` is fine.
- One entry holds a field with one operator once (`exclusion_invalid`): put the values in a list. A boolean in a list is `exclusion_operator_unsupported`.
- A selection of the rule must not start with `opentide_exclusion_` (`exclusion_duplicate`).
- There is no `raw` (`exclusion_operator_unsupported`).
- A YARA rule takes no exclusion: an applying entry is `exclusion_unsupported`.
- Every Sigma rule takes an entry otherwise: none is `exclusion_adds_alerts`.

An exclusion shared by several rules goes in `.opentide/configurations/exclusions.toml`, under `[[exclusions.match.harfanglab]]`, targeted by `rules` or `flags`. Entry fields, commands and the upkeep job: `opentide-rule`, `references/Exclusions.md`.
