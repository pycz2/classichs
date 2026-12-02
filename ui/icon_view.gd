class_name IconView
extends Control
## Draws one of Icons' symbols to fill its rect.

var kind := "NEUTRAL":
	set(v):
		kind = v
		queue_redraw()


## On a button (Icons.attach): alone in its middle, or left of its text.
func follow() -> void:
	var b := get_parent() as Button
	if b:
		position = Vector2(8, (b.size.y - size.y) / 2.0) if b.text != "" else (b.size - size) / 2.0


func _draw() -> void:
	Icons.paint(self, kind, Rect2(Vector2.ZERO, size))
