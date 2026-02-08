# README-Driven-Daydreaming-Suite

A Clarinet-powered collection of two simple, self-contained Clarity smart contracts that turn meta-software rituals into on-chain signals:

- coming-soon-tm-timestamp-verifier: Track how long features have been labeled "coming soon" using block height, and query durations.
- contribution-guidelines-irony-detector: Flag the delightful irony of having a CONTRIBUTING.md in a one-person, starless project by scoring signals provided by the maintainer.

This repository is intentionally minimal: the `main` branch contains project scaffolding plus this README. All contract development lives in the `development` branch.

## Why this exists
Many projects promise features that take a while to ship—or publish polished community docs for projects with no contributors. These contracts help quantify those vibes without cross-contract calls or external dependencies.

## Contracts at a glance

### 1) coming-soon-tm-timestamp-verifier
Purpose: Record when a feature first appears on a roadmap as "coming soon" (at the moment it's registered) and compute how long it has stayed there.

- Storage: a map of (feature-id) -> { first-seen-height, last-updated-height, active? }.
- Access control: only the contract deployer ("maintainer") can register or close items.
- Queries: get-duration-now, get-first-seen, get-status, list-stats-like counters.
- Time source: current block height (Clarity-safe and deterministic).

### 2) contribution-guidelines-irony-detector
Purpose: Score and expose a simple, deterministic “irony” heuristic for a repository:

- Inputs set by maintainer: stars, has-contributing-md?, contributor-count.
- Derived boolean: `is-ironic?` evaluates to true when `has-contributing-md` is true, `stars == 0`, and `contributors <= 1`.
- Exposes counters and last-updated height for transparency.

## Development workflow
- Write and edit contracts in `contracts/*.clar` on the `development` branch.
- Use `clarinet check` to validate contract syntax and types locally.
- Keep contracts self-contained—no traits, no cross-contract calls.

## Commands
- Initialize (already done): `clarinet new README-Driven-Daydreaming-Suite`
- Create a contract scaffold: `clarinet contract new <contract-name>`
- Type-check: `clarinet check`

## License
MIT
