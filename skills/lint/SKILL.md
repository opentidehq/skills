---
name: lint
license: EUPL-1.2
description: >-
  What to do with a finding of opentide lint: what each level (error, warning, advisory, info) asks of
  an agent, how to check the premises listed under assumes, when to change the rule and when to accept
  the finding with a "# opentide:allow <code> -- <reason>" comment, and what a good reason is. Also the
  questions no lint can ask about evasion: which harmless event uses up a first-seen alert, whether the
  log records the process that really started another, and whether an option can sit in a config file,
  with LOLBAS, GTFOBins and LOOBins for what else can do the same. Use when lint, the editor or CI
  reports a finding on an object, when a message asks a question, when adding, reviewing or removing an
  allow comment, or when writing a rule on a first-seen value, a parent process or a command-line option.
---

# Lint: answer each finding

`opentide validate` says whether an object is correct. `opentide lint` says what is worth a second look
in one that is. A finding ends in one of three ways: **the rule changes, a comment accepts the finding
with a reason, or a person decides.** It never ends because the output became quiet.

> **Pair with**: `opentide-rule` (the object), and the platform and query-language skills of the block
> (who writes a field, and which steadier field the log holds).

> **Since opentide 1.7.0**: the level `advisory`, the keys `group`, `level_from`, `assumes` and
> `skipped`, and the allow comment. An older engine ignores the comment and still reports the finding.
> Check with `opentide --version`. `opentide lint --help` and `opentide explain <code>` outrank this skill.

---

## 1. Read the findings

```bash
opentide --json lint --file objects/rules/<rule>.yaml
opentide explain <code>
```

Use `--json`. The text output shows `info` findings only with `--verbose`, so a run that looks clean can
still hold questions. There is no MCP tool for `lint`: `explain` gives the page of a code there.

| Key | Use it for |
|---|---|
| `severity` | What the finding asks of you (section 2) |
| `code`, `message`, `line` | What was found, and where |
| `assumes` | What the lint took for granted. Check it before you act (section 3) |
| `level_from` | The setting that gave the level: `default`, or an entry of `lint.toml` the team wrote |
| `help`, `explain` | What to do, and the command that prints the lint's page |

At the top level, `allowed` lists the findings a comment accepts, with the reason, and `skipped` what
could not be judged. **Skipped is not passed**: say so when you report.

---

## 2. What each level asks

| Level | It says | You | `lint --strict` |
|---|---|---|---|
| `error` | The rule cannot work | Fix it. Do not allow it | fails |
| `warning` | Something is wrong, and there is a fix | Fix it. Allow it only when the premise is false here, or the event holds nothing better | fails |
| `advisory` | Worth doing, the team decides | Fix it when the change is small and inside your task. Otherwise report it, and leave it | passes |
| `info` | A question | Answer it from evidence (section 3), then change, allow or ask | passes |

- **An `info` finding is a question, not a defect.** A lint may start at `info` when half of its findings
  were worth asking about. Changing a good rule to silence one makes the rule worse.
- **Stay inside the task.** Answer the findings on the objects you were asked to work on. List the
  others; do not repair a whole catalogue on the way.
- **Never quieten a finding with `lint.toml`.** It sets levels for the whole team. Propose a change to it
  on its own when a code is wrong for many rules, and let a person decide.

---

## 3. Check what the finding assumes

`assumes` holds sentences such as `user_agent.original is written by the caller`. The finding is only as
good as they are. For each one:

1. **Read it against this rule's source.** The same column can mean two things: in Microsoft Defender,
   `InitiatingProcessFileName` is the parent in `DeviceProcessEvents` and the program itself in
   `DeviceNetworkEvents`.
2. **Look for evidence**, in this order: the rule and its objective, the platform skill, the vendor's
   schema page, then the data. `opentide query` reads a tenant: ask a person first.
3. **Decide:**

| The premise | Do |
|---|---|
| holds, and the log has a better field | Change the rule |
| holds, and the log has nothing better | Allow it, and write what is given up |
| is false here, and you can show it | Allow it, and write the fact that makes it false |
| cannot be settled from what you have | Leave the finding, and ask the person that one question |

The last row matters most. "The scanner always runs from this path" is a claim about somebody's network.
If neither the repository nor the person says so, you do not know it, and it is not a reason.

When `assumes` is empty, the message and the page (`opentide explain <code>`) carry the question. The page
also says when a finding is safe to ignore.

---

## 4. Change the rule

- Prefer a field the attacker does not write to a cleverer match on one they do: the signer, the role, the
  original file name, or the full path from the drive on.
- Add the steady field to the exclusion instead of deleting the exclusion. Deleting it brings the noise
  back.
- Then ask what happens to an event that **lacks** the new field. The language decides. In ES|QL
  [a comparison with a null value gives null](https://www.elastic.co/docs/reference/query-languages/esql/esql-null-values),
  also under `NOT`, so the event is dropped and its alert is lost: add `OR role IS NULL`.
- A finding that names a missing program, call or folder is a suggestion. Add it only when it does what the
  objective describes. Otherwise it belongs to another rule.
- Then check that the rule still finds what it found: `opentide validate`, the same `lint` command, the
  rule's tests where it has them, and `opentide backtest` when the change can raise or drop alerts
  (`backtest`).

**What else can do this?** Three projects list what programs can be made to do. Use them to answer
"another way to do the same", and to find what a new rule on a program misses:

| Project | System | Ask it for |
|---|---|---|
| [LOLBAS](https://lolbas-project.github.io/) | Windows | What else can download, run, compile, copy or dump. The search takes a function, as in `/download` |
| [GTFOBins](https://gtfobins.org/) | Unix | What else can start a shell, or read, write, upload or download a file |
| [LOOBins](https://www.loobins.io/binaries/) | macOS | What else can discover, collect, persist or steal credentials, by tactic |

They are GPL-3.0 projects: link to an entry in `references`, and do not paste its text into an object.
A list never holds a renamed program or one the attacker brings, so do not call a rule complete because
every listed name is in it.

---

## 5. Allow the finding

```yaml
query: |  # opentide:allow exclusion_attacker_controlled -- only the Terraform role can call this API
  event.action: "DisableEbsEncryptionByDefault" and not user_agent.original: (*Terraform*)
```

The form is `# opentide:allow <code>[, <code>] -- <reason>`: codes, not groups, then two dashes and the
reason. It is a comment of the YAML file and never reaches a platform.

| Where it stands | What it covers |
|---|---|
| On the key of a block text (`query: \|`) | Every finding of that code in the whole text |
| At the end of another line | That line only, not what is nested below it |
| On a line of its own | The next line that is not blank and not a comment |

- **Inside a query, it is text.** Under `query: |` a `#` line is sent to the platform and allows nothing.
  Put the comment on the `query:` line.
- **On `query:`, one comment covers every finding of its code**, today's and later ones. If the query has
  two and only one is fine, fix the other first, and name in the reason what you accepted.
- A finding about something missing points at the nearest key that is there, and one about the file's name
  at `name`. Use the `line` of the finding.
- **`allow = false` in `lint.toml`** means that no comment lifts the finding. The team decided that: fix the
  rule, or ask.

### The reason

A reviewer has to be able to check it without asking you. Write the fact, not the verdict.

| Write | Do not write |
|---|---|
| `only the role deploy-prod can call this API, see the SCP in infra/org.tf` | `false positive` |
| `Linux file names are case-sensitive, and the binary is always lower case` | `reviewed` or `accepted risk` |
| `the event has no signer or path; a renamed copy raises "Renamed system tool"` | `needed to pass CI` |

No reason of that kind means no comment. Leave the finding, and ask.

Keep the code out of the rule's own fields. Where the rule's schema has `fidelity.blind_spots`, describe a
gap you accept there in plain words, for the analyst. Without that key, use the exclusion part of the
description.

### Keep the comments true

| Finding | Do |
|---|---|
| `allow_reason_missing` | The comment allows nothing yet. Add the code or a real reason, or fix the rule |
| `allow_code_unknown` | Copy the code from the finding. A group, or a code that only `validate` reports, is not accepted |
| `allow_unused` | The finding is gone. Delete that code from the comment |

When you edit a query under an allow comment, read its reason again. If your change makes it untrue, remove
the comment and answer the finding. Never write or widen a comment to get a change of yours past `--strict`.

---

## 6. Three questions no lint asks

Nothing in the query shows these gaps, so no finding reports them. Ask them yourself when you write or
review such a rule, and put the answer in the pull request.

### A first-seen rule: which harmless event would use up the alert?

*Rare or new values: Elastic `new_terms`, Datadog's new value rules, a join against a baseline.*

The rule alerts once for a new value. One harmless event with that value, sent first, makes the real one
old. Name that event: `aws s3 ls` from a new host, if the key is only the host.

- Can the key also hold **what was done** (the call, the command, the target), not only who or where? Then
  the harmless event no longer uses up the alert. Check the new alert rate: a longer key is new more often.
- Often "first time on this host" is the point, and the key is right. Keep it, and say what it gives up.

### A rule on a parent process: did that process really start it?

*Windows. A program can name any process as the parent of the one it starts, and the log records that name.*

- Does this source record the real one? Elastic Defend has `process.parent.Ext.real.pid`, set when the parent was
  forged, and `process.Ext.effective_parent.*` for a program started on another's behalf. For another source, read
  the vendor's schema page. Do not assume that a field with "creator" or "initiating" in its name is it.
- If the parent is the point of the rule (an Office program starts a shell), keep the test. Ask instead whether
  the child is suspicious enough for a rule that does not need the parent.

### A rule on a command-line option: can the option sit in a file?

*The attacker moves the option to a config file or an environment variable, and the command line never shows it.*

- Does the program read its options from somewhere else? `curl` reads [`.curlrc`](https://everything.curl.dev/cmdline/configfile)
  on every run, and `ssh` takes `ProxyCommand` from [`~/.ssh/config`](https://man.openbsd.org/ssh_config).
- If it does, more spellings of the option do not help. Propose a **second rule on the effect**: the connection
  the program makes, or the write to the config file. It is another signal of the objective, so propose it and
  do not fold it into this rule.

---

## 7. Report what you did

For each finding: the code, then **changed**, **allowed** (with the reason) or **open** (with the question).
Add what `skipped` left unjudged. A short list lets the reviewer check your answers, and shows at once where
you need theirs.

---

## Credit

The evasion lints and the questions of section 6 build on the
[Adversarial Detection Engineering framework](https://github.com/Adversarial-Detection-Engineering/Adversarial-Detection-Engineering-Framework)
by Nikolas Bielski and Daniel Koifman (MIT licence): Aggregation hijacking (ADE3-02), Lineage spoofing
(ADE3-05) and Ambient execution context (ADE3-07). What to do about each is opentide's.
