---
name: proton-pass-cli
description: Luke-specific Proton Pass CLI facts — API Credential items, the Agents vault, viewer-role limits, REASON length, v2.5.0 web login and extra password, the note size limit, stale PAT recovery, and the native export schema. Generic CLI usage comes from pass-cli agent instructions.
author: Luke
---

# Proton Pass CLI

Generic install, login, item read, and `pass://` usage are whatever `pass-cli agent instructions` prints for the installed CLI. Do not follow a vendored Homebrew or `curl | bash` guide. Install with the package order in `direct-action-preferences`.

This skill is only the behavior that the generated instructions get wrong on Luke's account.

## API Credential items

Store API tokens as **API Credential** custom items with fields `API Key`, `Secret`, `Expiry Date`, and `Permissions`, one item per token. Read a field with `--field "API Key"` straight into a mode `0600` file, then a credential helper that reads the file. Never put the value in argv or command output.

## Agents vault and viewer role

Luke's scoped agent token is usually **viewer**. `info`, `vault list`, `item list`, and `item view` work. Creates and updates fail with `NotAllowed`. Do not retry writes through a viewer agent, and do not bootstrap a broader session from secrets that agent can read.

Agent-created credentials belong in the **Agents** vault. Verify the agent can read them after saving. Access grants are an owner-authenticated operation. A viewer session cannot manage agents or PAT grants.

If a value must be used before Luke can save it, keep a root-only `0600` file, say that the Pass save is still pending, and delete the file after Pass-backed use works.

## Audit reason

Audited commands need `PROTON_PASS_AGENT_REASON`. Keep it specific and under 300 characters. Longer reasons are rejected before the operation runs.

## CLI v2.5.0

v2.5.0 (box, 2026-10-20) signs in through the web login only. There is no password prompt.

The account has an extra password. Commands that need it read `PROTON_PASS_EXTRA_PASSWORD`. After `source ~/.config/proton-pass-cli/env`, set it from `PROTON_PASS_LOGIN_EXTRA`:

```bash
export PROTON_PASS_EXTRA_PASSWORD="$PROTON_PASS_LOGIN_EXTRA"
```

Never print either value.

## Note size

`item update` on a note fails with `InvalidValue` at about 39.9 KB. That error looks like a role failure. Check `wc -c` first. On 2026-10-08, 39,815 bytes was accepted and 39,913 bytes was rejected. Split a larger note.

## Stale session

`pass-cli info` can report `non-existent session` while `pass-cli login` says `Already authenticated`. See [stale PAT recovery](references/stale-pat-recovery.md). Do not rotate a working token for that.

## SSH authentication and commit signing

When Proton Pass backs SSH or Git signing, inspect the existing user login monitor and SSH agent services before requesting new credentials. On a desktop with a stopped login monitor, start that existing service: its stored token can restore both the CLI session and the SSH agent. Do not replace the token or disable commit signing just because the services are stopped.

Use the configured Proton Pass socket for `SSH_AUTH_SOCK`. A socket file can outlive its process; require `ssh-add -l` to list identities before treating the agent as ready. Verify SSH authentication and the resulting commit signature after recovery. Keep shells pointed at the configured socket while the service starts so they can use it once ready.

If the monitor log says the stored token is `invalid, expired or has been deleted`, it is a server rejection, not a stale session: restarting the service or rebooting does not help. Only Luke can fix it, through the monitor's own "Run web login" (or "Store PAT") notification. After he signs in, restart the monitor service; otherwise it waits out its one-hour retry. Then require `ssh-add -l` again.

## Native export schema

When a native ZIP/JSON archive has to be validated, use the commit-pinned schema in [native export schema](references/native-export-schema.md). Vault IDs, item IDs, and pin state are not restored. Passkey objects stay opaque.

## Self-maintenance

This is a Luke-authored personal skill. Update it when a verified CLI or account fact here is wrong. Follow `personal-skill-maintenance`. Never record credential values.
