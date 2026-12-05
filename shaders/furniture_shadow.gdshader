shader_type canvas_item;

// Renders a smooth Gaussian-blurred silhouette drop shadow for any Texture2D or AtlasTexture.
// Samples outside the atlas region return 0 alpha so blur never clips or bleeds across atlas regions.

uniform sampler2D source_tex : filter_linear, repeat_disable;
uniform vec4 region_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 furniture_size = vec2(100.0, 100.0);
uniform float pad_px = 28.0;
uniform float blur_radius : hint_range(0.0, 48.0) = 14.0;
uniform vec4 shadow_color : source_color = vec4(0.02, 0.02, 0.05, 0.34);

float sample_silhouette(vec2 local_uv) {
	if (local_uv.x < 0.0 || local_uv.x > 1.0 || local_uv.y < 0.0 || local_uv.y > 1.0) {
		return 0.0;
	}
	vec2 atlas_uv = mix(region_uv.xy, region_uv.zw, local_uv);
	return texture(source_tex, atlas_uv).a;
}

void fragment() {
	vec2 quad_size = furniture_size + vec2(pad_px * 2.0);
	vec2 local_uv = (UV * quad_size - vec2(pad_px)) / furniture_size;

	if (blur_radius <= 0.01) {
		float a = sample_silhouette(local_uv);
		COLOR = vec4(shadow_color.rgb, shadow_color.a * a);
	} else {
		// 7x7 Gaussian kernel for silky-smooth edges with no visible stepping.
		vec2 step_uv = vec2(blur_radius / 3.0) / furniture_size;
		float sigma = 1.65;
		float inv_two_sigma_sq = 1.0 / (2.0 * sigma * sigma);
		float alpha_sum = 0.0;
		float weight_sum = 0.0;

		for (int y = -3; y <= 3; y++) {
			for (int x = -3; x <= 3; x++) {
				vec2 offset = vec2(float(x), float(y));
				float weight = exp(-dot(offset, offset) * inv_two_sigma_sq);
				alpha_sum += sample_silhouette(local_uv + offset * step_uv) * weight;
				weight_sum += weight;
			}
		}

		float blurred_alpha = alpha_sum / weight_sum;
		COLOR = vec4(shadow_color.rgb, shadow_color.a * blurred_alpha);
	}
}
