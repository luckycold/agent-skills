---
name: philosophia-cua-navigation
description: Use this when navigating, opening, clicking, or otherwise operating the desktop on the laptop. Any bot should drive that navigation with the CUA driver.
author: Luke
---

# Navigate the laptop with the CUA driver

Luke's rule (2026-12-23): any bot moving around his laptop uses the CUA driver for that navigation.

## Rule

1. When the task is to open an app, switch windows or monitors, click, type into a window, or otherwise navigate the desktop on the laptop, use the installed CUA driver (`cua-driver`).
2. Do not treat shell window commands, screenshots alone, or launching a URL as a substitute for driving the desktop with the CUA driver.
3. Inspect with the driver's window and accessibility tools, act with its click and input tools, then verify the result from the driver or a screenshot before saying the navigation is done.
4. Prefer element targets from a fresh accessibility snapshot, and do the snapshot and the click in one driver script so the target does not go stale between separate calls.
5. If the CUA driver cannot perform the step, say so and only then use another method.
