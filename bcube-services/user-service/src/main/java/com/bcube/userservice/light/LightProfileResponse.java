package com.bcube.userservice.light;

import java.time.Instant;

/** The profile, and whether the user ever saved one (false = the defaults). */
public record LightProfileResponse(LightProfileValues profile, boolean saved, Instant updatedAt) {
}
