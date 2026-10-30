
shader_type canvas_item;

uniform bool active = false;
uniform vec4 aura_color : source_color = vec4(1.0, 0.84, 0.0, 1.0);
uniform float thickness : hint_range(0.0, 20.0) = 2.0;

// Guarda a modulação do CanvasItem, incluindo sua transparência.
varying vec4 item_modulate;

void vertex() {
    item_modulate = COLOR;
}

void fragment() {
    vec4 tex_color = texture(TEXTURE, UV);

    if (active) {
        vec2 size = TEXTURE_PIXEL_SIZE * thickness;
        float alpha = 0.0;

        // Procura pixels opacos ao redor do sprite.
        int steps = 4;

        for (int x = -steps; x <= steps; x++) {
            for (int y = -steps; y <= steps; y++) {

                if (x == 0 && y == 0) {
                    continue;
                }

                vec2 offset = vec2(float(x), float(y))
                    * (size / float(steps));

                alpha += texture(TEXTURE, UV + offset).a;
            }
        }

        alpha = clamp(alpha, 0.0, 1.0);

        // Preserva o desenho original e cria a aura nos arredores.
        vec4 final_color = mix(aura_color, tex_color, tex_color.a);

        final_color.a = max(
            tex_color.a,
            alpha * aura_color.a
        );

        // Aplica a modulação do personagem.
        COLOR = final_color * item_modulate;

    } else {
        // Sem EPI: mostra o sprite normalmente.
        COLOR = tex_color * item_modulate;
    }
}
