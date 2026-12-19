class_name ObjectPool
extends Object
## Lightweight reusable object pool for Android 60 FPS stability (no GC/instantiation spikes).

static var _pools: Dictionary = {} # key -> Array[Node]


static func borrow_scene(pool_key: String, scene: PackedScene) -> Node:
	var arr: Array = _pools.get(pool_key, [])
	while not arr.is_empty():
		var inst: Variant = arr.pop_back()
		if is_instance_valid(inst) and inst is Node and not (inst as Node).is_queued_for_deletion():
			var n := inst as Node
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.set_process(true)
			n.set_physics_process(true)
			if n is CanvasItem:
				(n as CanvasItem).visible = true
				(n as CanvasItem).modulate = Color.WHITE
			return n
	_pools[pool_key] = arr
	return scene.instantiate() if scene != null else null


static func recycle_node(pool_key: String, node: Node, max_pool_size: int = 48) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	var arr: Array = _pools.get(pool_key, [])
	if arr.size() >= max_pool_size:
		node.queue_free()
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.set_process(false)
	node.set_physics_process(false)
	if node is CanvasItem:
		(node as CanvasItem).visible = false
	arr.append(node)
	_pools[pool_key] = arr


static func flush_all() -> void:
	for k in _pools.keys():
		var arr: Array = _pools[k]
		for n in arr:
			if is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
				(n as Node).queue_free()
	_pools.clear()
