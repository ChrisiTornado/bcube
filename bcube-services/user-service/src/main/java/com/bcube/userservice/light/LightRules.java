package com.bcube.userservice.light;

import java.util.List;

/**
 * What a light profile may contain - the ranges of the studio's LED strip (Govee H6159: brightness
 * 0-100, colour temperature 2000-9000 K, RGB 0-255). Web and app read them from
 * GET /api/users/light-rules instead of keeping their own copy.
 */
public record LightRules(int brightnessMin, int brightnessMax, int colorTemMin, int colorTemMax,
                         List<String> modes, List<String> scenes, LightProfileValues defaults) {

    public static final LightRules CURRENT = new LightRules(0, 100, 2000, 9000,
            List.of("white", "color", "scene"),
            List.of("sunset", "ocean", "forest", "campfire"),
            new LightProfileValues(70, "white", 4000, new LightProfileValues.Rgb(255, 135, 40), "sunset"));
}
