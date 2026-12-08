package com.bcube.userservice.light;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;

@Service
@RequiredArgsConstructor
public class LightProfileService {

    private final LightProfileRepository profiles;
    private final LightProfileChangeRepository changes;

    @Transactional(readOnly = true)
    public LightProfileResponse get(long userId) {
        return profiles.findById(userId)
                .map(profile -> new LightProfileResponse(profile.values(), true, profile.getUpdatedAt()))
                .orElseGet(() -> new LightProfileResponse(LightRules.CURRENT.defaults(), false, null));
    }

    /** Saves the setting; a real change is also added to the history (an unchanged save is not). */
    @Transactional
    public LightProfileResponse save(long userId, LightProfileValues values, String source) {
        LightProfile profile = profiles.findById(userId).orElseGet(() -> {
            LightProfile fresh = new LightProfile();
            fresh.setUserId(userId);
            return fresh;
        });
        boolean changed = profile.getMode() == null || !profile.values().equals(values);
        Instant now = Instant.now();
        if (changed) {
            profile.apply(values);
            profile.setUpdatedAt(now);
            profiles.save(profile);
            changes.save(LightProfileChange.of(userId, values, source, now));
        }
        return new LightProfileResponse(profile.values(), true, profile.getUpdatedAt());
    }
}
