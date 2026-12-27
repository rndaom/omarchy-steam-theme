#version 440

// Steam's updater and startup splash in the theme's colors: their grays run from
// a near-black to white, and become the same step from the theme's background to
// its text. What has color, the progress bar and the spinner, becomes the accent.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  vec4 background;
  vec4 foreground;
  vec4 accent;
};
layout(binding = 1) uniform sampler2D source;

const float DARKEST = 0.103;

void main() {
  vec3 pixel = texture(source, qt_TexCoord0).rgb;
  float light = clamp((dot(pixel, vec3(0.2126, 0.7152, 0.0722)) - DARKEST) / (1.0 - DARKEST), 0.0, 1.0);
  float chroma = max(pixel.r, max(pixel.g, pixel.b)) - min(pixel.r, min(pixel.g, pixel.b));
  vec3 color = mix(mix(background.rgb, foreground.rgb, light), accent.rgb, smoothstep(0.12, 0.7, chroma));
  fragColor = vec4(color, 1.0) * qt_Opacity;
}
