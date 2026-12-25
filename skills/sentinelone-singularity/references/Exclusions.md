# SentinelOne and opentide exclusions (opentide 1.6.0)

Mode `inline`: deploy writes `(<query>) AND !((E1) OR (E2))` into `condition.single_event.query`, or into **every** `condition.correlation.sub_queries[].query`, per tenant. The console exclusions of section 6 are separate.

```yaml
configurations:
  sentinel_one:
    exclusions:
      - name: backup-agent
        reason: The backup agent runs encoded PowerShell nightly.
        owner: soc-platform
        expires: 2027-06-30
        match:
          - {field: endpoint.name, starts_with: bkp-}
          - {field: src.process.name, is: backup.exe}
      - name: temp-installers
        reason: The packaging tool starts numbered temporary processes.
        owner: soc-platform
        expires: 2027-06-30
        raw: src.process.name matches '^tmp[0-9]+'
```

- `is`, `contains`, `starts_with`, `ends_with` and `cidr` compile, strings without case. Each condition first tests that the field is present (`endpoint.name = * AND …`), so an event without it stays.
- `cidr` is `net_ipsubnet`, IPv4 only, on a field that holds an address. A string on a number or boolean field is `exclusion_operator_unsupported`: write `is: 443`, without quotes.
- A sub-query longer than 8,192 characters with its exclusions is `exclusion_query`.
- `raw` (instead of `match`) is an S1QL expression of what is **removed**.
- Every rule takes an entry: none is `exclusion_adds_alerts`. In a correlation the filter acts on events before they are counted, so a sub-query's matches are lower.

An exclusion shared by several rules goes in `.opentide/configurations/exclusions.toml`, under `[[exclusions.match.sentinel_one]]`, targeted by `rules` or `flags`. Entry fields, commands and the upkeep job: `opentide-rule`, `references/Exclusions.md`.
