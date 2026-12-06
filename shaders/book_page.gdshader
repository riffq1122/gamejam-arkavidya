shader_type canvas_item;
// Bends a page's content to the perspective of assets/ui/recipe_book/buku.png: the page rect becomes a
// trapezoid whose top and bottom edges slope linearly from the outer edge to the spine (see BookPage).
// Works per vertex, so text stays sharp.

uniform vec4 page_rect;  // the page's unbent rect in canvas space (x, y, w, h)
uniform vec2 top_edge = vec2(0.0);     // top edge as a fraction of the height, at the left and right side
uniform vec2 bottom_edge = vec2(1.0);  // bottom edge, same

void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vec2 uv = (world - page_rect.xy) / page_rect.zw;
	float top = mix(top_edge.x, top_edge.y, uv.x);
	float bottom = mix(bottom_edge.x, bottom_edge.y, uv.x);
	uv.y = top + uv.y * (bottom - top);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(page_rect.xy + uv * page_rect.zw, 0.0, 1.0)).xy;
}
