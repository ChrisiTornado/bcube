package com.bcube.userservice.light;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;

/** A user's current light setting ("Mein Cube"). */
@Entity
@Table(name = "light_profiles")
@Getter
@Setter
@NoArgsConstructor
public class LightProfile {
    @Id
    @Column(name = "user_id")
    private Long userId;
    private int brightness;
    private String mode;
    @Column(name = "color_tem")
    private int colorTem;
    @Column(name = "color_r")
    private int colorR;
    @Column(name = "color_g")
    private int colorG;
    @Column(name = "color_b")
    private int colorB;
    private String scene;
    @Column(name = "updated_at")
    private Instant updatedAt;

    void apply(LightProfileValues values) {
        brightness = values.brightness();
        mode = values.mode();
        colorTem = values.colorTem();
        colorR = values.color().r();
        colorG = values.color().g();
        colorB = values.color().b();
        scene = values.scene();
    }

    LightProfileValues values() {
        return new LightProfileValues(brightness, mode, colorTem, new LightProfileValues.Rgb(colorR, colorG, colorB), scene);
    }
}
