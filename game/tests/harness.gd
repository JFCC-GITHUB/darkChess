extends RefCounted

var checks := 0
var failed := 0
var errors: Array[String] = []

func eq(actual, expected, label: String) -> void:
	checks += 1
	if actual != expected:
		failed += 1
		errors.append("%s: got %s expected %s" % [label, str(actual), str(expected)])

func ok(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		errors.append(label)

func report() -> Dictionary:
	return {"checks": checks, "failed": failed, "errors": errors}
