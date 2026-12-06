package com.bcube.bookingservice.service.dto.response;

import com.bcube.bookingservice.config.BookingRules;

import java.time.format.DateTimeFormatter;

/** {@link BookingRules} for clients; times as {@code HH:mm}, like the booking request. */
public record BookingRulesResponse(
        int slotMinutes,
        String defaultStart,
        String defaultEnd,
        int bookingHorizonMonths,
        int fullRefundHoursBefore,
        int lateRefundPercent
) {
    private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HH:mm");

    public static BookingRulesResponse of(BookingRules rules) {
        return new BookingRulesResponse(
                rules.slotMinutes(),
                rules.defaultStart().format(TIME),
                rules.defaultEnd().format(TIME),
                rules.bookingHorizonMonths(),
                rules.fullRefundHoursBefore(),
                rules.lateRefundPercent()
        );
    }
}
