class_name MWRuntime
extends RefCounted
## The clock seam, internal. Everything in the SDK that needs the time, a timer or a random
## number goes through one of these, so a test can drive them. This file is the only one that
## reads the clock.
##
## now_ms()                         epoch milliseconds
## set_timer(ms, kind, fn) -> Callable
##                                  calls fn once after ms; the returned Callable cancels it and is
##                                  safe to call after the timer fired. kind is one of
##                                  KIND_SLEEP (backoff, reconnect delay), KIND_TIMEOUT (a send's
##                                  15 s limit, the analytics flush) or KIND_HEARTBEAT (presence).
##                                  The caller says what a timer is; a runtime never guesses.
## random() -> float                uniform in [0, 1)
## ticks_ms() -> int                a monotonic real-time reading, to measure how long the game loop went
##                                  without running (a hidden browser tab). The base class returns 0
##                                  forever, which turns that check off: a runtime that moves its own
##                                  virtual clock in jumps keeps it off.
##
## The base class is the contract. SystemRuntime is the real one; tests bring their own (any object with these methods works).

const KIND_SLEEP := "sleep"
const KIND_TIMEOUT := "timeout"
const KIND_HEARTBEAT := "heartbeat"


## The device clock in epoch milliseconds, for pure helpers that have no runtime to ask
## (why_not_buyable without a `now`). Kept here: this is the one file that may read the clock.
static func system_now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


func now_ms() -> int:
	return 0


func set_timer(_ms: float, _kind: String, _fn: Callable) -> Callable:
	return Callable()


func random() -> float:
	return 0.0


func ticks_ms() -> int:
	return 0


## Waits ms on a "sleep" timer. A cancelled timer never wakes this, so callers that must be
## cancellable (the transport's backoff) use their own Waiter around set_timer instead.
func sleep(ms: float) -> void:
	var w := Waiter.new()
	set_timer(ms, KIND_SLEEP, w.fire)
	if not w.fired:
		await w.done


## One-shot wake-up that can be awaited whether it fires before or after the await starts.
class Waiter extends RefCounted:
	signal done
	var fired := false

	func fire() -> void:
		if fired:
			return
		fired = true
		done.emit()


## SceneTree timers: they run while the tree is paused and ignore Engine.time_scale, so a game
## that pauses or slows time does not stall retries, timeouts or heartbeats.
class SystemRuntime extends MWRuntime:
	var _host: Node

	func _init(host: Node) -> void:
		_host = host

	func now_ms() -> int:
		return MWRuntime.system_now_ms()

	func ticks_ms() -> int:
		return Time.get_ticks_msec()

	func set_timer(ms: float, _kind: String, fn: Callable) -> Callable:
		var tree := _host.get_tree() if is_instance_valid(_host) and _host.is_inside_tree() else null
		if tree == null:
			return Callable()
		# A SceneTreeTimer counts frame deltas, and the first delta can predate the timer, so it may
		# fire up to a frame early. The deadline is kept on the monotonic clock and an early firing
		# re-arms for the rest: a timer never fires before its delay.
		# state is a Dictionary so the lambdas share it by reference.
		var state := {"cancelled": false, "fn": fn, "timer": null, "arm": Callable(),
			"deadline": Time.get_ticks_msec() + int(ceilf(maxf(ms, 0.0)))}
		var on_timeout := func() -> void:
			if state["cancelled"]:
				return
			var left: int = state["deadline"] - Time.get_ticks_msec()
			if left > 0:
				(state["arm"] as Callable).call(left)
				return
			state["cancelled"] = true  # fired: a late cancel changes nothing
			state["arm"] = Callable()
			var f: Callable = state["fn"]
			state["fn"] = Callable()
			f.call()
		state["arm"] = func(after_ms: int) -> void:
			var timer := tree.create_timer(after_ms / 1000.0, true, false, true)
			timer.timeout.connect(on_timeout)
			state["timer"] = timer
		(state["arm"] as Callable).call(maxi(state["deadline"] - Time.get_ticks_msec(), 0))
		return func() -> void:
			if state["cancelled"]:
				return
			state["cancelled"] = true
			state["fn"] = Callable()  # drop what the timer would have called
			state["arm"] = Callable()
			var timer: SceneTreeTimer = state["timer"]
			if timer != null and timer.timeout.is_connected(on_timeout):
				timer.timeout.disconnect(on_timeout)

	func random() -> float:
		return randf()
