extends RefCounted
# Uvolni uzol az po dokonceni signalu, ktory ho prave emituje.
# Inak Godot 4.7 hlasi focus_entered / tree_exited a "freed during signal".

static func release_tree(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is OptionButton:
		var pop := (node as OptionButton).get_popup()
		if pop:
			pop.hide()
	if node is Control:
		var c := node as Control
		if c.has_focus():
			c.release_focus()
	for ch in node.get_children():
		release_tree(ch)

static func drop(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	release_tree(node)
	var parent := node.get_parent()
	if parent:
		parent.remove_child(node)
	node.call_deferred("queue_free")

static func reparent(node: Node, next: Node) -> void:
	if node == null or next == null or not is_instance_valid(node) or not is_instance_valid(next):
		return
	if node.get_parent() == next:
		return
	release_tree(node)
	node.reparent(next, false)
