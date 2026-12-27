class_name GodecoNavigation
extends RefCounted

## Emitted once the new branch is mounted and [member GodecoRouter.page] has been rebuilt.
signal complete
signal _transition_completed

## Null on the very first navigation of the session.
var from: GodecoPage
var to: GodecoPage
var is_cancelled: bool = false
var outgoing_root: Node
var incoming_root: Node

var _holds: Array[Callable] = []
var _transitions: Array[Callable] = []
var _completed_transitions: int = 0
var _detach_outgoing_before_transition: bool = false

## Aborts the navigation. Only honoured during [signal GodecoRouter.before_navigate].
func cancel() -> void:
	is_cancelled = true

## Registers pre-navigation work. Holds run sequentially; the callback must await any asynchronous
## work that should delay navigation. Callers do not await hold() itself.
func hold(cb: Callable) -> void:
	assert(cb.is_valid(), "GodecoNavigation: hold() requires a valid callable.")
	_holds.append(cb)

## Registers one visual track for the handoff between the live outgoing and incoming sibling roots.
## All registered tracks run concurrently. The callback must await its tween or other asynchronous
## work; returning tells GodecoRouter that track is complete. Callers do not await transition() itself.
func transition(cb: Callable) -> void:
	assert(cb.is_valid(), "GodecoNavigation: transition() requires a valid callable.")
	_transitions.append(cb)

## Requests that GodecoRouter detach the outgoing branch before transition tracks start. Use this when
## a fullscreen cover already hides the swap and outgoing cameras or canvases must stop affecting
## the incoming branch. Transitions that animate [member outgoing_root] must not call this method.
func detach_outgoing() -> void:
	_detach_outgoing_before_transition = true

func _should_detach_outgoing() -> bool:
	return _detach_outgoing_before_transition

func _has_holds() -> bool:
	return not _holds.is_empty()

func _await_holds() -> void:
	var holds: Array[Callable] = _holds.duplicate()
	_holds.clear()

	for cb: Callable in holds:
		if cb.is_valid():
			await cb.call()

func _await_transition() -> void:
	var transitions: Array[Callable] = _transitions.duplicate()
	_transitions.clear()
	_completed_transitions = 0

	for cb: Callable in transitions:
		_run_transition(cb)

	while _completed_transitions < transitions.size():
		await _transition_completed

func _run_transition(cb: Callable) -> void:
	if cb.is_valid():
		await cb.call()
	_completed_transitions += 1
	_transition_completed.emit()
