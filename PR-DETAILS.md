Title: Contracts for roadmap duration and irony scoring

Summary
This pull request introduces two self-contained Clarity contracts and associated project configuration under the development branch. The suite quantifies two project meta-signals:

- coming-soon-tm-timestamp-verifier: tracks how long roadmap items linger as "coming soon" using a deterministic logical clock.
- contribution-guidelines-irony-detector: computes a simple irony flag and score based on maintainer-provided repository signals.

Highlights
- Pure Clarity, no traits and no cross-contract calls
- Deterministic logical clocks in lieu of wall-time
- Clear read-only summaries for simple client display
- Passes `clarinet check` locally

What changed
- Added contracts/coming-soon-tm-timestamp-verifier.clar
- Added contracts/contribution-guidelines-irony-detector.clar
- Updated Clarinet.toml to register the new contracts
- Kept main branch minimal with initialization and README only

Testing notes
- Run `clarinet check` for syntax/type validation
- Optionally scaffold JS tests under `tests/` (Clarinet generated placeholders)

Risks and limitations
- Maintainer gating is optional until claimed; the first caller may establish ownership
- Logical time is transaction-driven, not block-driven

Migration
- None. Fresh deploy recommended.
