package com.bcube.userservice.light;

import com.bcube.security.util.ValidationPatterns;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

/** One light setting, as web and app send and receive it (same shape as their LightProfile). */
public record LightProfileValues(
        @NotNull @Min(value = 0, message = "Helligkeit muss zwischen 0 und 100 liegen")
        @Max(value = 100, message = "Helligkeit muss zwischen 0 und 100 liegen") Integer brightness,
        @NotBlank @Pattern(regexp = ValidationPatterns.LIGHT_MODE, message = "Unbekannter Lichtmodus") String mode,
        @NotNull @Min(value = 2000, message = "Farbtemperatur muss zwischen 2000 und 9000 K liegen")
        @Max(value = 9000, message = "Farbtemperatur muss zwischen 2000 und 9000 K liegen") Integer colorTem,
        @NotNull @Valid Rgb color,
        @NotBlank @Pattern(regexp = ValidationPatterns.LIGHT_SCENE, message = "Unbekannte Szene") String scene) {

    public record Rgb(
            @NotNull @Min(value = 0, message = "Farbwerte müssen zwischen 0 und 255 liegen") @Max(value = 255, message = "Farbwerte müssen zwischen 0 und 255 liegen") Integer r,
            @NotNull @Min(value = 0, message = "Farbwerte müssen zwischen 0 und 255 liegen") @Max(value = 255, message = "Farbwerte müssen zwischen 0 und 255 liegen") Integer g,
            @NotNull @Min(value = 0, message = "Farbwerte müssen zwischen 0 und 255 liegen") @Max(value = 255, message = "Farbwerte müssen zwischen 0 und 255 liegen") Integer b) {
    }
}
