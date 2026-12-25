# Sysdig exclusions (opentide 1.6.0)

Mode `native`: deploy adds one Falco exception per entry after the block's `exceptions`, named `opentide_<name>` (`-` written `_`), per tenant. A list in `is` or `cidr` is one row per value. Keep `exceptions` for what is true of the behaviour on every tenant; an entry says which matches are expected, where, why and until when.

```yaml
configurations:
  sysdig:
    exclusions:
      - name: ci-runner
        reason: The CI runner opens shells in build containers.
        owner: soc-platform
        expires: 2027-06-30
        match:
          - {field: container.image.repository, starts_with: registry.example.com/ci/}
          - {field: proc.pname, is: gitlab-runner}
      - name: scanner-subnet
        reason: The vulnerability scanner connects to every host.
        owner: soc-platform
        expires: 2027-06-30
        match:
          - {field: fd.rnet, cidr: 10.20.0.0/24}
```

| Field type | Operators | Compiled |
|---|---|---|
| Text (`proc.name`, `fd.name`) | `is`, `contains`, `starts_with`, `ends_with` | `glob` with both cases of each letter (`[bB][uU]`) |
| `evt.type` | `is`, with names of events | `=` |
| Number, boolean, IP address (`fd.sip`) | `is` | `=` |
| Network (`fd.net`, `fd.cnet`, `fd.snet`, `fd.lnet`, `fd.rnet`) | `cidr` | `=` |

- Anything else is `exclusion_operator_unsupported`: `cidr` on `fd.sip` (write `fd.snet`), a number the field cannot hold, an unquoted `1.10` on a text, a letter such as `é`, a comparison on a list.
- A field that is not one of the rule's `source` is `exclusion_field`.
- On a `windows` rule text takes only `contains`.
- **Tunings** compile by the source of the tuned rule: the block's `source`, else the tenant's snapshot (`opentide sync sysdig`), else a Falco default rule of that name. When none gives it, or the snapshot says `observation`, text takes only `contains`. Sync and commit the snapshot.
- There is no `raw` (`exclusion_operator_unsupported`): an exception is a structure.
- Beside an entry that applies, a block's own exception name must not start with `opentide_` (`exclusion_duplicate`).
- Every rule takes an entry: none is `exclusion_adds_alerts`.
- A deploy replaces the rule, so an exception added in the Sysdig console is removed.

An exclusion shared by several rules goes in `.opentide/configurations/exclusions.toml`, under `[[exclusions.match.sysdig]]`, targeted by `rules` or `flags`. Entry fields, commands and the upkeep job: `opentide-rule`, `references/Exclusions.md`.
