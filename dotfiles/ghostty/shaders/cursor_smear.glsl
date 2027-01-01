// Smooth Neovide-style cursor smear + dynamic tilt/skew + smooth glide interpolation for Ghostty
// (TokyoNight palette)
// - Glides smoothly from previous position to new position (faster on 1-char typing, smoother on line jumps)
// - Tilts forward like "/" when typing right, "\" when moving left, and settles upright
// Customize the constants below to taste (reload in Ghostty with Ctrl+Shift+,).

const vec4 TRAIL_COLOR = vec4(0.478, 0.635, 0.969, 0.65);        // TokyoNight Blue (#7aa2f7)
const vec4 TRAIL_COLOR_ACCENT = vec4(0.733, 0.604, 0.969, 0.45); // TokyoNight Purple (#bb9af7)
const float DURATION = 0.40;            // Trail fade duration (seconds)
const float SKEW_DURATION = 0.30;       // Tilt/skew settle duration (seconds)
const float MAX_SKEW = 0.35;            // Max horizontal slant ratio of cursor height (~19 deg "/")
const float GLIDE_DURATION_MIN = 0.08;  // Fast glide on single-character typing (seconds)
const float GLIDE_DURATION_MAX = 0.18;  // Smooth glide on line jumps / long moves (seconds)

float getSdfRectangle(in vec2 p, in vec2 xy, in vec2 b) {
    vec2 d = abs(p - xy) - b;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Exact perpendicular-distance SDF for a horizontally sheared rectangle centered at `center`
// with half-size `halfSize`. Positive `shear` shifts top right and bottom left ("/").
float getSdfShearedBox(in vec2 p, in vec2 center, in vec2 halfSize, in float shear) {
    vec2 local = p - center;
    float hh = max(halfSize.y, 1e-6);
    float slope = shear / hh;
    float normFactor = inversesqrt(1.0 + slope * slope);
    float dx = (abs(local.x - slope * local.y) - halfSize.x) * normFactor;
    float dy = abs(local.y) - halfSize.y;
    return max(dx, dy);
}

float seg(in vec2 p, in vec2 a, in vec2 b, inout float s, float d) {
    vec2 e = b - a;
    vec2 w = p - a;
    vec2 proj = a + e * clamp(dot(w, e) / max(dot(e, e), 1e-6), 0.0, 1.0);
    float segd = dot(p - proj, p - proj);
    d = min(d, segd);

    float c0 = step(0.0, p.y - a.y);
    float c1 = 1.0 - step(0.0, p.y - b.y);
    float c2 = 1.0 - step(0.0, e.x * w.y - e.y * w.x);
    float allCond = c0 * c1 * c2;
    float noneCond = (1.0 - c0) * (1.0 - c1) * (1.0 - c2);
    float flip = mix(1.0, -1.0, step(0.5, allCond + noneCond));
    s *= flip;
    return d;
}

float getSdfParallelogram(in vec2 p, in vec2 v0, in vec2 v1, in vec2 v2, in vec2 v3) {
    float s = 1.0;
    float d = dot(p - v0, p - v0);
    d = seg(p, v0, v3, s, d);
    d = seg(p, v1, v0, s, d);
    d = seg(p, v2, v1, s, d);
    d = seg(p, v3, v2, s, d);
    return s * sqrt(d);
}

vec2 normalizeCoord(vec2 value, float isPosition) {
    return (value * 2.0 - (iResolution.xy * isPosition)) / iResolution.y;
}

float antialiasing(float distance) {
    return 1.0 - smoothstep(0.0, normalizeCoord(vec2(2.0, 2.0), 0.0).x, distance);
}

float determineStartVertexFactor(vec2 a, vec2 b) {
    float condition1 = step(b.x, a.x) * step(a.y, b.y);
    float condition2 = step(a.x, b.x) * step(b.y, a.y);
    return 1.0 - max(condition1, condition2);
}

vec2 getRectangleCenter(vec4 rectangle) {
    return vec2(rectangle.x + (rectangle.z / 2.0), rectangle.y - (rectangle.w / 2.0));
}

float easeOutCubic(float x) {
    float t = 1.0 - x;
    return 1.0 - t * t * t;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    fragColor = texture(iChannel0, fragCoord.xy / iResolution.xy);

    if (iFocus == 0) {
        return;
    }

    float elapsed = max(iTime - iTimeCursorChange, 0.0);
    float maxDur = max(DURATION, max(SKEW_DURATION, GLIDE_DURATION_MAX));
    if (elapsed >= maxDur) {
        return;
    }

    vec2 vu = normalizeCoord(fragCoord, 1.0);
    vec2 offsetFactor = vec2(-0.5, 0.5);

    vec4 currentCursor = vec4(normalizeCoord(iCurrentCursor.xy, 1.0), normalizeCoord(iCurrentCursor.zw, 0.0));
    vec4 previousCursor = vec4(normalizeCoord(iPreviousCursor.xy, 1.0), normalizeCoord(iPreviousCursor.zw, 0.0));

    vec2 centerCC = getRectangleCenter(currentCursor);
    vec2 centerCP = getRectangleCenter(previousCursor);
    vec2 delta = centerCC - centerCP;
    float lineLength = length(delta);

    if (lineLength < 0.001) {
        return;
    }

    float halfW = currentCursor.z * 0.5;
    float halfH = currentCursor.w * 0.5;

    // Distance-aware glide duration: snappy for single chars, smooth for line jumps
    float jumpRatio = clamp(lineLength / max(currentCursor.w * 4.0, 1e-6), 0.0, 1.0);
    float glideDuration = mix(GLIDE_DURATION_MIN, GLIDE_DURATION_MAX, jumpRatio);
    float glideProgress = clamp(elapsed / glideDuration, 0.0, 1.0);
    float trailProgress = clamp(elapsed / DURATION, 0.0, 1.0);
    float skewProgress = clamp(elapsed / SKEW_DURATION, 0.0, 1.0);

    float easedGlide = easeOutCubic(glideProgress);
    float easedTrail = easeOutCubic(trailProgress);
    float easedSkew = easeOutCubic(skewProgress);

    // Interpolated moving cursor position (glides from previous to current)
    vec2 animatedCenter = mix(centerCP, centerCC, easedGlide);
    vec4 animCursor = vec4(animatedCenter.x - halfW, animatedCenter.y + halfH, currentCursor.z, currentCursor.w);

    // 1. Trail smear stretching from previous cursor to the gliding cursor
    float animLineLength = max(distance(animatedCenter, centerCP), 0.001);
    float vertexFactor = determineStartVertexFactor(animCursor.xy, previousCursor.xy);
    float invertedVertexFactor = 1.0 - vertexFactor;

    vec2 v0 = vec2(animCursor.x + currentCursor.z * vertexFactor, animCursor.y - currentCursor.w);
    vec2 v1 = vec2(animCursor.x + currentCursor.z * invertedVertexFactor, animCursor.y);
    vec2 v2 = vec2(previousCursor.x + currentCursor.z * invertedVertexFactor, previousCursor.y);
    vec2 v3 = vec2(previousCursor.x + currentCursor.z * vertexFactor, previousCursor.y - previousCursor.w);

    float sdfTrail = getSdfParallelogram(vu, v0, v1, v2, v3);
    float distToAnim = distance(vu, animatedCenter);
    float trailFade = clamp(distToAnim / animLineLength, 0.0, 1.0);
    float timeFade = 1.0 - easedTrail;

    vec4 gradColor = mix(TRAIL_COLOR, TRAIL_COLOR_ACCENT, trailFade);
    float trailAlpha = antialiasing(sdfTrail) * timeFade * (1.0 - trailFade * 0.65) * gradColor.a;

    // 2. Dynamic horizontal tilt/skew on the gliding cursor body ("/" right, "\" left)
    float horizDir = sign(delta.x);
    float horizStrength = clamp(abs(delta.x) / max(currentCursor.w * 1.2, 1e-6), 0.0, 1.0);
    float tiltFactor = (1.0 - easedSkew) * horizStrength;
    float shear = horizDir * MAX_SKEW * halfH * tiltFactor;

    vec2 uprightCenter = currentCursor.xy - (currentCursor.zw * offsetFactor);
    float sdfCurrentCursor = getSdfRectangle(vu, uprightCenter, currentCursor.zw * 0.5);
    float sdfAnimatedCursor = getSdfShearedBox(vu, animatedCenter, vec2(halfW, halfH), shear);

    vec3 outRgb = fragColor.rgb;

    // While gliding or tilted, hide the upright native cursor at the destination
    float hideNative = max(
        1.0 - smoothstep(0.88, 1.0, glideProgress),
        smoothstep(0.02, 0.22, tiltFactor)
    );
    if (hideNative > 0.001) {
        float uprightAlpha = antialiasing(sdfCurrentCursor) * hideNative;
        outRgb = mix(outRgb, iBackgroundColor, clamp(uprightAlpha, 0.0, 1.0));
    }

    // Draw trail smear between previous position and the gliding cursor
    if (trailProgress < 1.0 && trailAlpha > 0.001) {
        outRgb = mix(outRgb, gradColor.rgb, clamp(trailAlpha, 0.0, 1.0));
    }

    // Draw the gliding + tilted cursor on top
    if (hideNative > 0.001) {
        float animAlpha = antialiasing(sdfAnimatedCursor) * hideNative;
        vec3 cursorRgb = (iCurrentCursorColor.a > 0.01) ? iCurrentCursorColor.rgb : TRAIL_COLOR.rgb;
        outRgb = mix(outRgb, cursorRgb, clamp(animAlpha, 0.0, 1.0));
    }

    fragColor.rgb = outRgb;
}
