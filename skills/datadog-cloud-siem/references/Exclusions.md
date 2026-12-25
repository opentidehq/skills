# Datadog exclusions (opentide 1.6.0)

Mode `inline`: deploy writes `(<query>) -((E1) OR (E2))` into every query of the rule, per tenant.

```yaml
configurations:
  datadog:
    exclusions:
      - name: qualys-scanner
        reason: The Qualys scanner logs on to every host.
        owner: soc-platform
        expires: 2027-06-30
        match:
          - {field: "@network.client.ip", cidr: 10.20.0.0/24}
      - name: scanner-account
        reason: The scanner account fails logons by design.
        owner: soc-platform
        expires: 2027-06-30
        raw: "@usr.name:svc_scanner"
```

- `match` takes `cidr` on an `@` attribute, `is` with numbers and booleans, and string operators only for a value with **no letter** (`"123456789012"`, `10.20.`): Datadog compares attributes with case. Anything else is `exclusion_operator_unsupported`.
- So a user, host or process name uses `raw`: a search expression of what is **removed**, with the case you write.
- An entry that could add alerts is refused (`exclusion_adds_alerts`): `new_value`, `anomaly`, `impossible_travel`, a `sum`, or a condition other than `>` or `>=` a number.
- These are not Datadog's suppression rules, which opentide does not manage.

An exclusion shared by several rules goes in `.opentide/configurations/exclusions.toml`, under `[[exclusions.match.datadog]]`, targeted by `rules` or `flags`. Entry fields, commands and the upkeep job: `opentide-rule`, `references/Exclusions.md`.
