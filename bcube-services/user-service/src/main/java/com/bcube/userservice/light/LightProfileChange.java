package com.bcube.userservice.light;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;

/** One saved change of a light setting: the data the recommendations learn from. */
@Entity
@Table(name = "light_profile_changes")
@Getter
@Setter
@NoArgsConstructor
public class LightProfileChange {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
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
    /** "web" or "app" */
    private String source;
    @Column(name = "changed_at")
    private Instant changedAt;

    static LightProfileChange of(long userId, LightProfileValues values, String source, Instant at) {
        LightProfileChange change = new LightProfileChange();
        change.userId = userId;
        change.brightness = values.brightness();
        change.mode = values.mode();
        change.colorTem = values.colorTem();
        change.colorR = values.color().r();
        change.colorG = values.color().g();
        change.colorB = values.color().b();
        change.scene = values.scene();
        change.source = source;
        change.changedAt = at;
        return change;
    }
}
