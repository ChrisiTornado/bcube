package com.bcube.userservice.service.dto.request;

import com.bcube.security.util.ValidationPatterns;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Shared by /api/notifications/booking-confirmed, /booking-cancelled, /booking-reminder
 * and /booking-code.
 * refundNote is only ever populated for the cancelled case; the other two ignore it.
 */
@Data
public class BookingNotificationRequest {
    @NotBlank
    @Pattern(regexp = ValidationPatterns.EMAIL, message = ValidationPatterns.EMAIL_MESSAGE)
    private String email;

    @NotBlank
    private String firstName;

    @NotBlank
    private String studioName;

    @NotBlank
    private String date;

    @NotBlank
    private String time;

    private String refundNote;

    /** Only for /booking-code: the door code and from when it opens the lock ("HH:mm"). */
    private String code;
    private String codeValidFrom;
}
