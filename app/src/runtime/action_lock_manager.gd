extends Node

## Zentrale Aktionssperre (ActionLockManager).
## Garantiert, dass während eines Dialogs, einer Zwischensequenz, einer Animation,
## einer Gegenstandsübergabe oder eines Raumwechsels niemals eine zweite Aktion
## gestartet werden kann – inklusive sicherem Notfall-Reset gegen dauerhafte Blockaden.

signal lock_state_changed(is_locked: bool, active_reason: String)

var _active_locks: Dictionary = {} # token -> {"reason": String, "started_ms": int}
var _next_token: int = 1


func is_locked() -> bool:
	return not _active_locks.is_empty()


func can_start_player_action() -> bool:
	return _active_locks.is_empty()


func get_active_reason() -> String:
	if _active_locks.is_empty():
		return ""
	var first_key = _active_locks.keys()[0]
	return str(_active_locks[first_key].get("reason", ""))


func acquire_lock(reason: String) -> int:
	var clean_reason := reason.strip_edges()
	if clean_reason.is_empty():
		clean_reason = "interaction"
	var token := _next_token
	_next_token += 1
	var was_locked := is_locked()
	_active_locks[token] = {
		"reason": clean_reason,
		"started_ms": Time.get_ticks_msec(),
	}
	if not was_locked:
		lock_state_changed.emit(true, clean_reason)
	return token


func try_start_exclusive_action(reason: String) -> int:
	## Startet eine Spieleraktion nur, wenn aktuell KEINE andere Aktion aktiv ist.
	## Gibt ein gültiges Token (> 0) zurück oder -1, wenn die Aktionsleiste gesperrt ist.
	if is_locked():
		return -1
	return acquire_lock(reason)


func release_lock(token: int) -> void:
	if not _active_locks.has(token):
		return
	_active_locks.erase(token)
	lock_state_changed.emit(is_locked(), get_active_reason())


func force_unlock_all(diagnostic_reason: String = "error_recovery") -> void:
	## Sicherheitsnetz: Gibt bei unerwarteten Fehlern oder Abbruch im Testmodus
	## die Bedienung garantiert wieder frei.
	if _active_locks.is_empty():
		return
	push_warning("ActionLockManager: Notfall-Freigabe ausgelöst (%s)." % diagnostic_reason)
	_active_locks.clear()
	lock_state_changed.emit(false, "")
