class_name BookPage
extends ScrollContainer
## One page of the book (Buku Resep, Papan Pesanan pop-up): everything inside is bent to the page's
## perspective by shaders/book_page.gdshader. top_edge / bottom_edge = where the page's top and bottom
## edges sit (fraction of this rect's height) at its left and right side, measured from buku.png.

const PAGE_SHADER: Shader = preload("res://shaders/book_page.gdshader")

@export var top_edge: Vector2 = Vector2.ZERO
@export var bottom_edge: Vector2 = Vector2.ONE

var _material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	_material.shader = PAGE_SHADER
	_material.set_shader_parameter(&"top_edge", top_edge)
	_material.set_shader_parameter(&"bottom_edge", bottom_edge)
	material = _material


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	# Every frame while open: the book moves when the window is resized, and the pop-up rebuilds its cards.
	_material.set_shader_parameter(&"page_rect", get_global_rect())
	for child: Node in find_children("*", "CanvasItem", true, false):
		(child as CanvasItem).use_parent_material = true
