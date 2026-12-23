# Pull-request staging on Sysdig Secure

Read with `../SKILL.md` section 3.

From the release after opentide 1.4.1, a pull request's `PREVIEW` job creates rules as well as
updating them.

- **Marker.** Deploy writes the tag `opentide_uuid:<uuid>` last among a rule's tags on every create
  and update, also when the block sets `tags`. Do not remove or rewrite it in Sysdig Secure.
- **Find before create.** A rule with no id in `.opentide/states/deployment/` is looked up by its
  exact name (`GET /api/secure/rules/groups?name=`, once per tenant and name per run). It is
  adopted when exactly one custom rule of that name, not a tuning and not bound to another rule,
  holds the tag as a whole tag in exact case (`sysdig_rule_adopted`, `adopted: true` in `--json`),
  then handled as a recorded rule. With no rule of the name it is created; a rule of the name that
  does not qualify is still `sysdig_rule_name_taken`.
- **Several** rules holding the tag fail the rule (`sysdig_rule_duplicated`): nothing is written
  until all but one are deleted on the tenant.
- **A failed lookup** fails the rule (`sysdig_rule_lookup_failed`) and never leads to a create.
- **Closed unmerged.** `opentide deploy retire-staging` deletes the staging copy of a pull request
  closed without merging, from the pull request's inflight id record, after reading the rule by its
  id and checking it carries the marker: a copy without the marker is left, and one the tenant no
  longer holds counts as deleted.
- **Tunings** carry no tag and are never adopted: with no recorded id, a custom tuning of the name
  that no state binds is `sysdig_rule_name_taken`.
- **Falco macros and lists are not covered yet**: they are not adopted by name, so a pull
  request's job still refuses to create a new one (`deployment_state_unpersisted`) until
  opentidehq/opentide#4383 lands. Updates of entries already recorded still run.
