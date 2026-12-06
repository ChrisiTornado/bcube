package com.bcube.bookingservice.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalTime;

/**
 * The booking rules, from {@code bcube.booking.rules.*}. booking-service applies them (new bookings,
 * storno refunds); the web and the app read them from {@code GET /api/bookings/rules} instead of
 * keeping their own copy.
 *
 * @param slotMinutes           start and end times lie on this grid (minutes after midnight)
 * @param defaultStart          the range a booking form preselects when it is free
 * @param defaultEnd            see defaultStart
 * @param bookingHorizonMonths  how far ahead a cube can be booked
 * @param fullRefundHoursBefore a storno at least this many hours before the start is refunded in full
 * @param lateRefundPercent     the refund for a later storno
 */
@ConfigurationProperties("bcube.booking.rules")
public record BookingRules(
        @DefaultValue("15") int slotMinutes,
        @DefaultValue("12:00") LocalTime defaultStart,
        @DefaultValue("15:00") LocalTime defaultEnd,
        @DefaultValue("12") int bookingHorizonMonths,
        @DefaultValue("24") int fullRefundHoursBefore,
        @DefaultValue("50") int lateRefundPercent
) {
    public static final BookingRules DEFAULTS =
            new BookingRules(15, LocalTime.NOON, LocalTime.of(15, 0), 12, 24, 50);

    public BookingRules {
        if (slotMinutes <= 0 || 60 % slotMinutes != 0) {
            throw new IllegalArgumentException("bcube.booking.rules.slot-minutes must divide 60");
        }
    }

    /** Percent of the payment refunded when a booking starting at {@code start} is cancelled at {@code now}. */
    public int refundPercent(Instant start, Instant now) {
        return Duration.between(now, start).toHours() >= fullRefundHoursBefore ? 100 : lateRefundPercent;
    }

    public boolean isOnGrid(LocalTime time) {
        return time.getSecond() == 0 && (time.getHour() * 60 + time.getMinute()) % slotMinutes == 0;
    }
}
