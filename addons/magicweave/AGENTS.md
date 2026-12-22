# Rules for a coding agent using the Magicweave Godot addon

Read `README.md` (in this folder, `addons/magicweave/`) first. These rules are the short list.

## Use the real names

- The addon is GDScript for Godot 4.5.2+. The autoload is `Magicweave`. The client is a `MagicweaveClient`.
- Every method is the TypeScript name in snake_case: `start_session`, `wallet_history`, `open_box`, `use_charge`.
- Open a session with `await Magicweave.connect_player({...})`. It returns a `MagicweaveResult`.
- Do not invent a name. Look it up in `client.gd`, `room.gd`, `realtime.gd`, `magicweave.gd` or `analytics.gd` in this folder. If it is not a `func` there, it does not exist.

## The five Godot-only names

Godot already uses `connect`, `get`, `set` and `is`, so five names differ from the TypeScript SDK:

| TypeScript | Godot |
|---|---|
| `connect` | `connect_player` |
| `room.get` | `room.get_entry` |
| `room.set` | `room.set_entry` |
| `room.remove` | `room.remove_entry` |
| `error.is` | `error.is_code` |

Every other name is the TS name in snake_case.

## Never `@magicweave/sdk` here

`@magicweave/sdk` is the web (TypeScript) SDK. Do not import it, install it, or copy its code into a Godot project. Do not use `fetch`, `HTTPClient`, `HTTPRequest` or `WebSocketPeer` to call Magicweave yourself. The addon does that.

## Results, not exceptions

- Every network call returns a `MagicweaveResult` (`ok`, `value`, `error`). Always `await` it and check `res.ok`.
- Branch on `res.error.code` with `MagicweaveErrorCodes.*`, never on `message`.
- `value` can be `null` where the answer is "nothing there" (a missing room entry, a missing save, no active session).

## Never provision at runtime

Currencies, stats, items, leaderboards, shops, wheels, boxes, streaks, entry costs and rules are defined beforehand, in the Magicweave console or with the Magicweave MCP tools. The game only reads and reports. Do not write code that creates or edits a definition. If something is missing, say so and ask the user to define it.

## Ids the game saves before a write

A write that pays out or changes something takes an id the game chooses:

| Call | Id |
|---|---|
| `report` | `event_id` (1 to 255 characters) |
| `start_session` | `session_key` |
| `charge` | `entry_id` (1 to 200 characters) |
| `consume` | `consume_id` |
| `use_charge` | `use_id` |
| `spin` | `spin_id` |
| `open_box` | `draw_id` |
| `buy` | `purchase_id` |

- Make the id yourself. The SDK never does, and never changes it.
- **Save the id (a file, `ConfigFile`, the player's save) before the call.** After a crash, call again with the same id. A repeated answer is a success. Charges, item movements, spins, draws and purchases carry `replayed`. `report` and `start_session` do not (the effects of `report` can have their own `replayed`, but a missing one does not prove a first delivery): a replayed `report` is the same `event_id`, possibly with a new `received_at`, so never use it to dedupe or count.
- A new action gets a new id. A retry of the same action gets the same id.
- `write_save`, `put_document`, `patch_document` and `room.set_entry` take `expected_version` (0 creates, the version you read updates, -1 replaces). That is a version check, not an id.
- Never retry `create_document` by hand after a retryable error: it is sent once, the server picks the id, and a second call can create a second document. The same goes for `ad_intent`. (Sign-in is also sent once.)
- A game never sends a player id. `report` has no such field.

## Keys

- The **client key** (client id and secret) goes in the game.
- A **server key never goes in a game**, not in code, project settings, an export preset or a scene. If `report` fails with `server_credential_in_game_build`, the build holds a server key: stop, tell the user to issue a client key and rotate the server key.
- Never print, log or commit a secret.

## Other things to get right

- GDScript `/` on two ints drops the remainder. Do not split an amount with it unless rounding down is meant.
- The token store defaults to memory. For players who stay signed in, pass `MagicweaveTokenStores.platform("<game>")`. It is obfuscation, not a vault: do not describe it as secure.
- Realtime is read-only: `rt.on("event" | "presence" | "status", ...)`. Writes go over HTTP (`room.set_entry`). A status of `live` with `resumed: false` means the stream restarted and events may be missed: re-read your state. On the web, a hidden tab drops the player from the roster after about 40 seconds.
- Call `client.close()` when you are done with a client. It sends no `present: false`, so `await rt.close()` first to leave a room at once. Call `await client.analytics.flush()` before `get_tree().quit()` if the last events matter, and turn off `auto_accept_quit`, or a player closing the window skips the flush.
- Only Android's OS pause (`NOTIFICATION_APPLICATION_PAUSED`) closes sockets. A paused `SceneTree` does not pause the SDK.
- Write the brand as "Magicweave", only the M in capitals.
