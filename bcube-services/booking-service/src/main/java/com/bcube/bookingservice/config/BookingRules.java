package com.bcube.bookingservice.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalTime;
import java.util.List;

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
 * @param lateRefundPercent     the refund for a later storno, down to noRefundHoursBefore
 * @param noRefundHoursBefore   a storno closer to the start than this gets nothing back
 * @param checkInOpensMinutesBefore     check-in opens this long before the start; the door
 *                                      code opens the lock from then too. Must be shorter than breakMinutes, so the previous
 *                                      session has a few minutes to leave before the next one can open the door
 * @param checkOutGraceMinutes          check-out stays possible this long after the end
 * @param incidentMaxImages             photos per incident report
 * @param reminderMinutesBeforeStart    app notification before the start (0 = none)
 * @param reminderMinutesBeforeEnd      app notifications before the end
 * @param emailReminderHoursBeforeStart the reminder mail goes out within this many hours before the start
 * @param bookingLeadMinutes            a booking (and its payment) must be made at least this long before the start
 * @param paymentHoldMinutes            an unpaid booking holds its time this long, then it expires
 * @param breakMinutes                  free time between two bookings of the same cube (cleaning, handover)
 * @param accessCodeOfflineHoursBefore  the app may download the door code this long before the start and keep it
 *                                      on the phone, so it works without signal at the door (shown only after the check-in)
 * @param offlineReportHours            a check-in/-out made without signal may be sent this long afterwards
 * @param accessCodeMinutesBefore       the customer gets the door code (by mail and in web/app) this long before the
 *                                      start; the lock accepts it from {@link #accessValidFrom}
 */
@ConfigurationProperties("bcube.booking.rules")
public record BookingRules(
        @DefaultValue("15") int slotMinutes,
        @DefaultValue("12:00") LocalTime defaultStart,
        @DefaultValue("15:00") LocalTime defaultEnd,
        @DefaultValue("12") int bookingHorizonMonths,
        @DefaultValue("48") int fullRefundHoursBefore,
        @DefaultValue("50") int lateRefundPercent,
        @DefaultValue("0") int checkInOpensMinutesBefore,
        @DefaultValue("60") int checkOutGraceMinutes,
        @DefaultValue("3") int incidentMaxImages,
        @DefaultValue("60") int reminderMinutesBeforeStart,
        @DefaultValue({"30", "15", "5"}) List<Integer> reminderMinutesBeforeEnd,
        @DefaultValue("24") int emailReminderHoursBeforeStart,
        @DefaultValue("60") int bookingLeadMinutes,
        @DefaultValue("15") int paymentHoldMinutes,
        @DefaultValue("15") int breakMinutes,
        @DefaultValue("12") int accessCodeOfflineHoursBefore,
        @DefaultValue("24") int offlineReportHours,
        @DefaultValue("60") int accessCodeMinutesBefore,
        @DefaultValue("24") int noRefundHoursBefore
) {
    public static final BookingRules DEFAULTS =
            new BookingRules(15, LocalTime.NOON, LocalTime.of(15, 0), 12, 48, 50, 0, 60, 3, 60, List.of(30, 15, 5), 24, 60, 15, 15, 12, 24, 60, 24);

    public BookingRules {
        if (slotMinutes <= 0 || 60 % slotMinutes != 0) {
            throw new IllegalArgumentException("bcube.booking.rules.slot-minutes must divide 60");
        }
        // Inside the break, so the previous session is never still on the lock; no break: from the start.
        if (checkInOpensMinutesBefore < 0 || (checkInOpensMinutesBefore > 0 && checkInOpensMinutesBefore >= breakMinutes)) {
            throw new IllegalArgumentException(
                    "bcube.booking.rules.check-in-opens-minutes-before must be shorter than break-minutes (handover time)");
        }
        reminderMinutesBeforeEnd = reminderMinutesBeforeEnd == null ? List.of() : List.copyOf(reminderMinutesBeforeEnd);
    }

    /** The earliest start a booking made at {@code now} may have. */
    public Instant earliestStart(Instant now) {
        return now.plus(Duration.ofMinutes(bookingLeadMinutes));
    }

    /** An unpaid booking created at {@code createdAt} expires at this time. */
    public Instant paymentExpiresAt(Instant createdAt) {
        return createdAt.plus(Duration.ofMinutes(paymentHoldMinutes));
    }

    /** Until when a booking ending at {@code end} can be checked out. */
    public Instant checkOutClosesAt(Instant end) {
        return end.plus(Duration.ofMinutes(checkOutGraceMinutes));
    }

    /** From when a booking starting at {@code start} can be checked in. */
    public Instant checkInOpensAt(Instant start) {
        return start.minus(Duration.ofMinutes(checkInOpensMinutesBefore));
    }

    /**
     * From when the door code of a booking starting at {@code start} opens the lock: together with
     * the check-in, so whoever checks in early can go in. The break keeps it clear of the previous session.
     */
    public Instant accessValidFrom(Instant start) {
        return checkInOpensAt(start);
    }

    /** From when the customer sees the door code of a booking starting at {@code start} and gets it by mail. */
    public Instant accessCodeVisibleFrom(Instant start) {
        return start.minus(Duration.ofMinutes(accessCodeMinutesBefore));
    }

    /** From when the app may keep the door code of a booking starting at {@code start} on the phone. */
    public Instant accessCodeOfflineFrom(Instant start) {
        return start.minus(Duration.ofHours(accessCodeOfflineHoursBefore));
    }

    /** Percent of the payment refunded when a booking starting at {@code start} is cancelled at {@code now}. */
    public int refundPercent(Instant start, Instant now) {
        long hours = Duration.between(now, start).toHours();
        if (hours >= fullRefundHoursBefore) {
            return 100;
        }
        return hours >= noRefundHoursBefore ? lateRefundPercent : 0;
    }

    public boolean isOnGrid(LocalTime time) {
        return time.getSecond() == 0 && (time.getHour() * 60 + time.getMinute()) % slotMinutes == 0;
    }
}
