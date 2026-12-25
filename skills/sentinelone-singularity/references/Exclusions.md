# SentinelOne and opentide exclusions (opentide 1.6.0)

From opentide 1.6.0: mode `inline`, **not compiled yet** (`pending`). An entry that applies is `exclusion_unsupported`, failing `validate` and that tenant's deploy, so do not write one: keep the carve-out in the query, commented with owner, reason and review date. The console exclusions of section 6 are separate.

```yaml
exclusions: # the shape for configurations.sentinel_one; refused today
  - {name: backup-agent, reason: Known benign, owner: soc-platform, expires: 2027-06-30, match: [{field: src.process.name, is: backup.exe}]}
```

Once compiled, every query of the rule takes `AND !((E1) OR (E2))`, strings compare without case and `cidr` is IPv4 only. Entry fields, commands and the upkeep job: `opentide-rule`, `references/Exclusions.md`.
