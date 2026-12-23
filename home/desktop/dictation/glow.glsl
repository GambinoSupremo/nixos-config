// Soft wave along the bottom of the window being dictated into.
// Bands from glow.py: low = fade, middle = voice level, high = transcribing.
vec4 window(vec2 uv) {
  vec4 c = umbriel_sample(uv);
  float fade = umbriel_audio_spectrum(0.15);
  if (fade < 0.004) return c;
  float level = umbriel_audio_spectrum(0.5);
  float busy = umbriel_audio_spectrum(0.85);

  float x = uv.x * umbriel_size.x;
  float y = (1.0 - uv.y) * umbriel_size.y;
  float edge = min(x, umbriel_size.x - x);
  float t = umbriel_time;

  float wave = 0.5 + 0.25 * sin(x / 190.0 + t * 1.6) + 0.15 * sin(x / 103.0 - t * 2.1) + 0.10 * sin(x / 310.0 - t * 0.8);
  float corner = exp(-edge / 55.0);
  float height = (16.0 + level * (24.0 + 96.0 * wave) + corner * (34.0 + 80.0 * level)) * (0.35 + 0.65 * fade);

  float body = 1.0 - smoothstep(0.0, 1.0, y / height);
  float line = exp(-y / 3.5);
  float side = exp(-edge / 4.0) * exp(-y / (90.0 + 220.0 * level));
  // While transcribing, a brighter patch sweeps across.
  float sweep = busy * exp(-pow((fract(t * 0.9) * 1.4 - 0.2 - uv.x) * 5.0, 2.0));

  vec4 tint = umbriel_palette_count > 0 ? umbriel_palette_at(0.0) : vec4(0.48, 0.64, 1.0, 1.0);
  float grain = fract(sin(dot(uv * umbriel_size, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
  float a = clamp(body * body * (0.82 + 0.15 * sweep) + line * 0.55 + side * 0.5 + grain * 0.012, 0.0, 0.95) * fade;
  vec3 color = mix(tint.rgb * 1.08, vec3(1.0), 0.40 * line + 0.12 * body * body + 0.3 * sweep * body);
  return vec4(mix(c.rgb, min(color, 1.0), a), max(c.a, a));
}
