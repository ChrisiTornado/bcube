package com.bcube.userservice.service.dto.request;

import jakarta.validation.constraints.NotNull;

/** Email preferences: only the booking reminder can be turned off. */
public record PreferencesRequest(@NotNull(message = "Einstellung fehlt") Boolean bookingReminders) {
}
