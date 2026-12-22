# Changelog

## [2.3.0] - 2026-12-22

- Event effects have `replayed` (that rule had already applied this event) and `stat_delta` (how far the rule moved a stat).
- A refused reward with reason `reward_limit_reached` has `reset_at`: when the limit opens again.
- A leaderboard has `period_ends_at`: when this period closes.
- The README says which platforms are tested (Linux, macOS and the web), and that an Android export needs the Internet permission.

## [2.2.1] - 2026-12-21

- The repository's front page has a README: install in three steps, a first call, and links to the full guide and docs. No code changes.

## [2.2.0] - 2026-12-21

First public release of the Magicweave addon for Godot 4.5.2 and later. GDScript only. No native code, no threads. It is numbered 2.2.0 to match the TypeScript SDK and the API contract it is tested against. The licence is Apache-2.0.

- Sign in: `Magicweave.connect_player()` signs in (guest, or the other providers your environment allows) or resumes the stored session. `sign_in_providers()` and `request_sign_in_code()` work before a session exists.
- Sessions: tokens refresh on their own, a refused refresh ends the session (`on_session_ended`), `sign_out()` is local.
- Token stores: `memory` (default), `file` (desktop and Android), `browser` (web) and `platform` (browser on web, file elsewhere). A store that fails is reported to `on_store_error` and never signs the player out. If a store cannot read the saved session at launch, the SDK signs in but writes nothing to that store for that client's life, so the saved player survives; a store marks unreadable-for-good data with `MagicweaveStoreFailure.corrupt`, and then the new session replaces it.
- Every REST call of the Magicweave game API as a method of the client: wallet, currencies, stats, events, entry costs, items, wheels, boxes, streaks, shops, coins, leaderboards, game sessions, saves, documents, profile, consents and account deletion. Each returns a `MagicweaveResult`; nothing throws.
- Typed models and error codes (`MWModels`, `MagicweaveErrorCodes`), generated from the contract.
- Realtime: `client.realtime()`, `room.watch()` and `room.join()` give a resumable view of events and a room's roster. Reconnects use backoff and resume from the last `seq`. Room state with `get_entry`, `set_entry` and `remove_entry`.
- Analytics: an optional PostHog mirror of the events you report, with consent, `flush()` and a persisted consent decision.
- Lifecycle: pause and resume close and reopen realtime sockets and flush analytics.
- Editor plugin: enabling it adds the `Magicweave` autoload and the project settings `magicweave/base_url`, `client_id`, `client_secret` and `realtime_url`.
- `AGENTS.md` in the addon folder: the short rules for a coding agent that writes game code with the addon.
- Five names differ from the TypeScript SDK because Godot already uses the TS name: `connect_player`, `get_entry`, `set_entry`, `remove_entry`, `is_code`.
- Known limits: a hidden browser tab pauses the game, so the player drops off room rosters until the tab returns. Analytics queued in the last seconds before the game closes can be lost. See the README.
- Tested on Linux and macOS (Godot 4.5.2 and 4.7.2) and in Chromium (web). Windows is expected to work and is untested. Android has not been tested on a device.
