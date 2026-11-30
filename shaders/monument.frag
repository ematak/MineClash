#version 320 es

precision highp float;

#include <flutter/runtime_effect.glsl>

layout(location = 0) uniform vec2 u_resolution;
layout(location = 1) uniform float u_time;
layout(location = 2) uniform vec3 u_accent;

layout(location = 0) out vec4 fragColor;

float sdRoundBox(vec3 p, vec3 b, float r) {
  vec3 q = abs(p) - b + r;
  return length(max(q, vec3(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

float sdCappedCylinder(vec3 p, float h, float r) {
  vec2 d = abs(vec2(length(p.xz), p.y)) - vec2(r, h);
  return min(max(d.x, d.y), 0.0) + length(max(d, vec2(0.0)));
}

vec2 nearer(vec2 a, vec2 b) {
  return a.x < b.x ? a : b;
}

vec2 map(vec3 p) {
  vec2 res = vec2(p.y + 1.02, 1.0);

  float plinth = sdRoundBox(p - vec3(0.0, -0.78, 0.0), vec3(1.35, 0.14, 0.86), 0.045);
  float step1 = sdRoundBox(p - vec3(0.0, -0.54, 0.0), vec3(1.05, 0.11, 0.66), 0.035);
  float step2 = sdRoundBox(p - vec3(0.0, -0.34, 0.0), vec3(0.78, 0.09, 0.48), 0.03);

  float slab = sdRoundBox(p - vec3(0.0, 0.08, 0.0), vec3(0.46, 0.52, 0.10), 0.025);
  float mouth = sdRoundBox(p - vec3(0.0, -0.04, 0.14), vec3(0.17, 0.24, 0.16), 0.045);
  slab = max(slab, -mouth);

  float pillarL = sdCappedCylinder(p - vec3(-0.70, 0.02, 0.0), 0.66, 0.09);
  float pillarR = sdCappedCylinder(p - vec3(0.70, 0.02, 0.0), 0.66, 0.09);
  float capL = sdCappedCylinder(p - vec3(-0.70, 0.68, 0.0), 0.04, 0.13);
  float capR = sdCappedCylinder(p - vec3(0.70, 0.68, 0.0), 0.04, 0.13);
  float beam = sdRoundBox(p - vec3(0.0, 0.76, 0.0), vec3(0.96, 0.065, 0.13), 0.02);
  float band = sdRoundBox(p - vec3(0.0, 0.48, 0.10), vec3(0.50, 0.026, 0.028), 0.008);

  res = nearer(res, vec2(plinth, 2.0));
  res = nearer(res, vec2(step1, 2.0));
  res = nearer(res, vec2(step2, 2.0));
  res = nearer(res, vec2(slab, 2.0));
  res = nearer(res, vec2(pillarL, 2.0));
  res = nearer(res, vec2(pillarR, 2.0));
  res = nearer(res, vec2(capL, 3.0));
  res = nearer(res, vec2(capR, 3.0));
  res = nearer(res, vec2(beam, 3.0));
  res = nearer(res, vec2(band, 3.0));
  return res;
}

vec3 surfaceNormal(vec3 p) {
  float e = 0.0025;
  return normalize(vec3(
    map(p + vec3(e, 0.0, 0.0)).x - map(p - vec3(e, 0.0, 0.0)).x,
    map(p + vec3(0.0, e, 0.0)).x - map(p - vec3(0.0, e, 0.0)).x,
    map(p + vec3(0.0, 0.0, e)).x - map(p - vec3(0.0, 0.0, e)).x
  ));
}

float softShadow(vec3 ro, vec3 rd) {
  float res = 1.0;
  float t = 0.05;
  for (int i = 0; i < 18; i++) {
    float h = map(ro + rd * t).x;
    res = min(res, 14.0 * h / t);
    t += clamp(h, 0.03, 0.2);
    if (res < 0.02 || t > 3.2) {
      break;
    }
  }
  return clamp(res, 0.0, 1.0);
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 uv = (frag - u_resolution * 0.5) / max(u_resolution.y, 1.0);
  uv.y += 0.22;

  float turn = sin(u_time * 6.2831853);
  float yaw = 0.55 + turn * 0.62;
  vec3 ro = vec3(sin(yaw) * 6.4, 1.35 + turn * 0.08, cos(yaw) * 6.4);
  vec3 target = vec3(0.0, -0.08, 0.0);
  vec3 forward = normalize(target - ro);
  vec3 right = normalize(cross(forward, vec3(0.0, 1.0, 0.0)));
  vec3 up = cross(right, forward);
  vec3 rd = normalize(uv.x * right + uv.y * up + 1.15 * forward);

  vec3 lightDir = normalize(vec3(0.48, 0.86, 0.22));
  float horizon = clamp(rd.y * 0.9 + 0.28, 0.0, 1.0);
  vec3 sky = mix(vec3(0.035, 0.05, 0.075), vec3(0.18, 0.32, 0.46), horizon);
  float sun = pow(clamp(dot(rd, lightDir), 0.0, 1.0), 42.0);
  sky += vec3(1.0, 0.84, 0.58) * sun * 0.62;

  float traveled = 0.0;
  float material = -1.0;
  for (int i = 0; i < 56; i++) {
    vec2 hit = map(ro + rd * traveled);
    if (hit.x < 0.0018) {
      material = hit.y;
      break;
    }
    traveled += hit.x;
    if (traveled > 12.0) {
      break;
    }
  }

  vec3 color = sky;
  if (material > 0.0) {
    vec3 pos = ro + rd * traveled;
    vec3 n = surfaceNormal(pos);
    vec3 fillDir = normalize(vec3(-0.65, 0.35, 0.45));
    float lambert = clamp(dot(n, lightDir), 0.0, 1.0);
    float fill = clamp(dot(n, fillDir), 0.0, 1.0);
    float shade = softShadow(pos + n * 0.03, lightDir);
    float cavity = clamp(map(pos + n * 0.09).x / 0.09, 0.0, 1.0);
    float ambient = (0.07 + 0.16 * clamp(n.y * 0.5 + 0.5, 0.0, 1.0)) * cavity;
    vec3 halfDir = normalize(lightDir - rd);
    float ndh = clamp(dot(n, halfDir), 0.0, 1.0);
    float rim = pow(1.0 - clamp(dot(n, -rd), 0.0, 1.0), 2.0);

    vec3 albedo = vec3(0.34, 0.3, 0.26);
    vec3 specular = vec3(1.0, 0.95, 0.86);
    float shine = 0.08;
    float power = 22.0;

    if (material < 1.5) {
      float lineX = smoothstep(0.02, 0.0, abs(fract(pos.x * 0.85) - 0.5) - 0.48);
      float lineZ = smoothstep(0.02, 0.0, abs(fract(pos.z * 0.85) - 0.5) - 0.48);
      albedo = vec3(0.07, 0.075, 0.08) + vec3(0.04) * max(lineX, lineZ);
      shine = 0.04;
    } else if (material > 2.5) {
      albedo = mix(vec3(0.62, 0.64, 0.68), u_accent, 0.72);
      specular = mix(vec3(1.0, 0.97, 0.9), u_accent, 0.35);
      shine = 1.15;
      power = 90.0;
    }

    vec3 lit = albedo * (ambient + lambert * shade * 1.25 + fill * 0.22);
    lit += specular * pow(ndh, power) * shine * shade;
    lit += vec3(0.55, 0.72, 0.9) * rim * 0.38;
    float fog = 1.0 - exp(-0.018 * traveled * traveled);
    color = mix(lit, sky, fog);
  }

  color = pow(max(color, vec3(0.0)), vec3(0.4545));
  fragColor = vec4(color, 1.0);
}
