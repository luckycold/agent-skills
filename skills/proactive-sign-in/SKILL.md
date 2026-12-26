---
name: proactive-sign-in
description: Use before any login, sign-in, reauth, or credential setup on Luke's own machines or home network, including Home Assistant add-ons, self-hosted services, local web UIs, CLIs, and browser logins. Always log in automatically when that only establishes a pure pre-login state; ask first only when including or activating the credential itself triggers writes or other side effects just from running.
author: Luke
---

# Proactive sign-in

Luke's standing rule (2026-12-25): do not leave a sign-in on his own machines or home network waiting on him.

## Always log in

Always log in automatically when all the login does is establish a pure pre-login state, such as session tokens, saved credentials, or a signed-in browser, on a machine Luke owns that is secured on his network.

This covers anything that is not logged in or that adds extra capability: Home Assistant add-ons, self-hosted services, local web UIs, CLIs, and browser logins. Pull the credentials yourself through the usual credential route, finish the sign-in, and verify the logged-in state.

## Only exception

Ask Luke first only when including or activating the credential itself triggers writes or other side effects just from running. Example: dropping an API key into a project that immediately starts making writes on its own.

An ordinary login that only creates a session is not that exception.

## Self-maintenance

This is a Luke-authored personal skill. Update it when Luke changes this sign-in rule. Follow `personal-skill-maintenance`. Never record credential values.
