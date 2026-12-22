# Magicweave for Godot

The Magicweave game backend for Godot 4.5.2 and later: sign-in, wallet, stats, items, shops, saves, rooms and realtime. GDScript only, with no threads, so it works in a single-threaded web export. Tested on Linux, macOS and the web (Chromium). Windows and Android exports have not been tested yet: see Platforms.

Version 2.3.0.

## Install

Pick one.

- **Release zip (the usual way).** Download `magicweave-godot-<version>.zip` from the releases page of `https://github.com/FortuneCasablancas/magicweave-godot` and unzip it in your project folder. It holds `addons/magicweave/`, including `AGENTS.md` (rules for a coding agent; point your agent at it).
- **Copy the folder.** Clone `https://github.com/FortuneCasablancas/magicweave-godot` at a release tag (for example `v2.3.0`) and copy its `addons/magicweave` into your project's `addons/` folder.
- **Godot Asset Store.** A listing follows later. The zip above is the same files.

Then turn it on: **Project > Project Settings > Plugins > Magicweave > Enable**. This adds the `Magicweave` autoload and four project settings (`magicweave/base_url`, `magicweave/client_id`, `magicweave/client_secret`, `magicweave/realtime_url`). Options you pass to `connect_player()` win over these settings.

## Keys

The **client key** (a client id and secret) goes in the game. It is made for that.

A **server key never goes in a game.** Anyone can read it out of the build. If a build is signed in with a server key, `report()` fails with `server_credential_in_game_build`. Issue a client key on the Connect & SDKs screen and rotate the server key.

## Define things beforehand

The game only reads and reports. It never creates currencies, stats, items, leaderboards, shops, wheels or any other definition at runtime. Define them before you ship, in the Magicweave console or with the Magicweave MCP tools. Then the game reads the wallet, reports events, and the rules you defined pay out.

## A first call

```gdscript
extends Node

var client: MagicweaveClient

func _ready() -> void:
    var res: MagicweaveResult = await Magicweave.connect_player({
        "base_url": "https://api.example.com",   # or the project setting
        "client_id": "YOUR_CLIENT_ID",
        "client_secret": "YOUR_CLIENT_SECRET",   # a client key, never a server key
        "sign_in": {"provider": "guest", "identifier": "a-stable-id-for-this-install"},
    })
    if not res.ok:
        push_warning(res.error.message)
        return
    client = res.value
    print("player ", client.player_id)

    # Report an event. Save event_id first (see "Ids"). The id is made up here (a placeholder), and the
    # save is yours to write: a file, a ConfigFile or the player's save. Do this before the call.
    var event_id := "level-3-done-1"            # placeholder: make a new, unique id per action
    save_pending_event_id(event_id)             # your own function: write it to disk now
    var rep: MagicweaveResult = await client.report({
        "event_id": event_id,
        "type": "level_completed",
        "data": {"level": 3},
    })
    if not rep.ok:
        push_warning(rep.error.message)

    # Read the wallet.
    var wal: MagicweaveResult = await client.wallet()
    if wal.ok:
        for b in wal.value:
            print(b.currency_key, ": ", b.balance)
```

`connect_player` is the only way to get a client. For a guest, `identifier` is a stable per-install id that your game makes and saves. Keep it, so the player keeps the same account. A stored session wins over `sign_in`: to sign in as someone else, call `client.sign_out()` first.

Calls are coroutines. Always `await` them.

## Names

Every method has the TypeScript SDK's name in snake_case (`startSession` is `start_session`). Five names are different, because Godot already uses `connect`, `get`, `set` and `is_` on every object:

| TypeScript | Godot | Why |
|---|---|---|
| `connect` | `connect_player` | `Object.connect` is Godot's signal API |
| `room.get` | `room.get_entry` | `Object.get` reads a property |
| `room.set` | `room.set_entry` | `Object.set` writes a property |
| `room.remove` | `room.remove_entry` | kept in step with `get_entry` and `set_entry` |
| `error.is` | `error.is_code` | keeps the `is_` family for Godot's own checks |

## Token stores

The store keeps the session between runs. Pass it as `token_store`.

```gdscript
"token_store": MagicweaveTokenStores.platform("my-game"),
```

- `MagicweaveTokenStores.memory()` is the default. The session lives as long as the process.
- `MagicweaveTokenStores.file(key)` is for desktop and Android (not tested on a device yet). One file, `user://magicweave/<key>.session`, replaced safely on each save.
- `MagicweaveTokenStores.browser(key)` is for the web. It uses `localStorage` under `magicweave:<key>`.
- `MagicweaveTokenStores.platform(key)` is the browser store on the web and the file store everywhere else.

You can also pass your own object with `load()`, `save(session)` and `clear()`.

**Not a vault.** The file store keeps the session on the device. The file is encrypted with a key made from the device id and your store key. That is obfuscation, not secure storage: anyone who can run code as the player, or copy the file with the device id, can read it. The browser store is plain `localStorage`, readable by every script on the page. What is stored is the session: the access token, the refresh token, when the access token expires, and the player and environment ids. Nothing else.

A store that cannot read or write never fails a call. The error goes to `on_store_error` (or `push_warning`), the session carries on in memory, and a stored session that is damaged counts as no session. If a store cannot *read* the saved session at launch (a locked file, a storage hiccup), the SDK signs in but never writes to that store again for the life of that client, so the saved player is still there next launch. After a protected load failure the player plays as a temporary session that is not saved: any progress made in that run may not come back, and calling `connect_player` again retries the load. A store marks "this entry can never be read" by returning `MagicweaveStoreFailure.new(message, true)` (`corrupt`); then the new session is saved over it. Leave `corrupt` false when unsure. The file and browser stores mark only bad bytes. Tokens are never put in a log or an error message.

## Errors and results

Every network call returns a `MagicweaveResult`. Nothing throws. (`realtime()`, `join()`, `watch()`, `close()` and the analytics calls are not network calls of that kind and return something else.)

```gdscript
var res: MagicweaveResult = await client.wallet()
if not res.ok:
    var e: MagicweaveError = res.error
    if e.is_code(MagicweaveErrorCodes.INSUFFICIENT_BALANCE):
        show_not_enough()
    elif e.is_retryable:
        show_try_again()
    else:
        push_warning(e.message)
    return
var balances = res.value
```

- `res.ok` is true on success. `res.value` is a model, an array of models, or `null` where the answer is "nothing there".
- `res.error` has `status`, `code`, `message`, `hint`, `docs_url`, `request_id` and `retry_after`.
- Branch on `code` (use the `MagicweaveErrorCodes` constants), never on `message`.
- `is_retryable`, `is_auth_failure`, `is_permission_failure` and `is_session_ended` answer the usual questions.
- The SDK already retries what is safe to retry, up to three sends in all. A retryable error you see has used them up, with three exceptions that are sent once and never retried: `ad_intent`, `create_document` and sign-in. A retryable error from those has not been retried. Do not retry `create_document` by hand: the server picks the document id, so a second call can create a second document. Check the collection first, or use `put_document` with an id you choose.
- Options are checked before anything is sent. A bad or unknown option returns `invalid_configuration` and never echoes a secret.
- Pass `on_session_ended` (a `Callable` that gets the error) to learn when a refresh was refused. Later calls then fail at once with `is_session_ended`.

## Leaderboard

```gdscript
var res: MagicweaveResult = await client.leaderboard("weekly_score", {"limit": 10})
if res.ok:
    var board = res.value
    for e in board.entries:
        print(e.rank, " ", e.display_name, " ", e.score)
    if board.standing != null:
        print("you are rank ", board.standing.rank, " of ", board.total)
```

`leaderboard(board, options)` reads a board that you defined beforehand. `board` is its key. `options` is optional and has two keys: `limit` (an int, 1 to 100; the server's default is 20) and `league` (a String, for a board with leagues; left out, the player's own). Any other key, or the wrong type, returns `invalid_configuration` and sends nothing.

`res.value` is a leaderboard model: `entries` (the ranked players, each with `rank`, `player_id`, `display_name` and `score`), `standing` (this player's own row, or `null` when they have no score yet), `total`, `period`, `period_ends_at` and `league`. `period_ends_at` is when this period closes, for a countdown; it is `null` on a board with no end, and in the past once a board has finished. The game never writes a score here: it reports an event, and the rules you defined put the score on the board.

## Ids

A call that pays out or changes something takes an id **you** choose: `event_id` for `report`, `entry_id` for `charge`, `consume_id`, `use_id`, `spin_id`, `draw_id`, `purchase_id`, and `session_key` for `start_session`. The SDK never makes one up and never changes one. Resends use the same id, so nothing is paid twice.

**Save the id before you make the call.** If the game crashes, start again with the same id. A repeated answer is a success, and what it looks like depends on the call:

- Charges, item movements, spins, draws and purchases carry a `replayed` field. `replayed: true` means the server had this id already and returned the first answer.
- `report` and `start_session` have no `replayed` field on the answer itself (`EventAccepted` and `GameSession`). A replay of `report` is the same `event_id` answered again, possibly with a new `received_at`. Do not use `received_at`, or the act of getting an answer, to count events or to dedupe: the id is what dedupes.
- Each entry of `report`'s `effects` has its own `replayed`: `true` means that rule had already applied this event and nothing moved now. When it is missing, that does not prove this was the first delivery. `stat_delta` is how far the rule moved a stat (on a replay, the first answer's amount). Both are `null` when the server leaves them out.
- A `refused` entry with reason `reward_limit_reached` has `reset_at`: when the limit opens again. It is `null` for other reasons.

## Integer division

In GDScript, `/` on two ints gives an int and drops the remainder. `7 / 2` is `3`, not `3.5`. Amounts and balances are ints, so splitting one (`price / 2`, `balance / 3`) silently rounds down. Use floats when you need the fraction (`float(a) / b`) and round on purpose (`floori`, `roundi`). Free-form data you send (event data, documents, room values) is turned into an int when a float is a whole number, as in JavaScript.

## Realtime rooms

```gdscript
var room := client.room("table-1")

var rt: MagicweaveRealtime = room.join()   # on the roster; room.watch() is a spectator
rt.on("status", func(s: Dictionary) -> void: print(s["state"]))
rt.on("event", func(e: Dictionary) -> void: print(e))
rt.on("presence", func(p: Dictionary) -> void: print(p["type"]))   # sync, join, leave

# Room state is over HTTP.
var entry: MagicweaveResult = await room.get_entry("turn")
await room.set_entry("turn", {"player": 2}, 0)   # 0 creates, the version you read updates, -1 replaces
await room.remove_entry("turn")

await rt.close()
```

- `client.realtime({...})` opens one connection. With no `room` it is not tied to a room. With `room` set it watches that room and also joins its roster, unless `join` is `false`. Options: `room`, `types`, `from`, `join`, `url`.
- A connection reconnects by itself and resumes from the last `seq`. `rt.on("status", ...)` tells you the state (`connecting`, `live`, `reconnecting`, `closed`).
- `on()` returns a `Callable` that removes the listener.
- Listeners run on the main thread.

**A hidden browser tab (web).** Godot's web main loop stops while the tab is in the background. The SDK cannot send heartbeats then. After about 40 seconds (the server's presence lease) the player drops off the room roster. When the tab comes back, the SDK rejoins. A socket that was not polled for more than 5 seconds is dropped and resumed from its last `seq`. When the server can replay from that `seq`, no event is skipped. When it cannot, it restarts the stream: the status is `live` with `resumed: false`. On `resumed: false`, events may have been missed, so re-read your state (for a room, `get_entry`) instead of trusting what you saw before. This is a limit of the engine and is accepted. Do not rely on a player staying on a roster while their tab is hidden.

**A close at the wrong moment (desktop).** On native Godot a room that closes for being too large (`4011`), or a few other stops, can go from `connecting` straight to `closed` with no `live` in between. The closing reason is still delivered.

On Android, when the OS pauses the app (`NOTIFICATION_APPLICATION_PAUSED`), the SDK closes its sockets and reconnects when the app resumes (not tested on a device yet). Desktop has no such pause. A paused `SceneTree` (`get_tree().paused = true`) does not pause the SDK: the autoload keeps running, so sockets, heartbeats and timers carry on.

## Analytics

An optional mirror of your events to PostHog. Pass a `posthog` option with a `phc_` key:

```gdscript
"posthog": {"key": "phc_...", "consent": false, "persist": true},
```

```gdscript
client.analytics.set_consent(true)    # start sending (the player said yes)
client.analytics.set_consent(false)   # stop and drop what is unsent
await client.analytics.flush()        # send what is queued, now
```

Nothing is sent without consent. With `persist`, the decision is stored with the player's consents. A PostHog personal key (`phx_`) is refused.

**Closing the game loses the last events.** Events queued in the last 10 seconds before the game quits (up to 19) are lost. This is measured: the batch does not reach the server when the game quits in the same frame. If you need them, call `await client.analytics.flush()` before `get_tree().quit()`. That does not help when the player closes the window, because Godot quits at once by default: turn off `auto_accept_quit` (`get_tree().auto_accept_quit = false`), handle `NOTIFICATION_WM_CLOSE_REQUEST` yourself, flush, then quit. On the web nothing is flushed when the tab closes. On Android the flush on pause is best effort, and not tested on a device yet.

## Closing the client

```gdscript
client.close()
```

This cancels timers and realtime connections (without telling the server the player left a room: `client.close()` sends no `present: false`, so the player stays on the roster until the lease lapses, about 40 seconds. To leave a room at once, `await rt.close()` first), abandons calls in flight (they finish with `network_error`, "client closed") and refuses later calls. It is safe to call twice. The autoload also closes every client when the game exits. `client.sign_out()` is different: it ends the session on this device and clears the store.

## Platforms

- Linux and macOS: tested (Godot 4.5.2 and 4.7.2).
- Windows: expected to work. Not tested.
- Web: tested in Chromium. Single-threaded exports are supported.
- Android: not tested on a device yet. In your Android export preset, tick **Permissions > Internet** (the `INTERNET` permission), or the game cannot reach the server.

## Licence

Apache-2.0. See `LICENSE`.
