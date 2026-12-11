# Security Policy

## Reporting a Vulnerability

Window Organizer runs un-sandboxed with Accessibility permission and can close, quit and
force quit other apps, so security reports are taken seriously.
Please **do not** open a public issue for security problems.

Instead, use GitHub's private vulnerability reporting
(**Security → Report a vulnerability** on this repository).

You'll get an acknowledgement within a few days. Once a fix is available it will be released
and the report disclosed, with credit unless you prefer otherwise.

## Scope

Window Organizer acts on your Mac. Its network use is the update check (the release feed on GitHub) and, in release
builds, the feedback and usage relay (see [README, Privacy](README.md#privacy)). Relevant areas:
the global shortcut handler, the Accessibility window actions (minimize / close), and app
termination through `NSRunningApplication`.
