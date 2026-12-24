package com.bcube.bookingservice.service.dto.response;

import com.bcube.bookingservice.config.BookingRules;

import java.time.format.DateTimeFormatter;
import java.util.List;

/** {@link BookingRules} for clients; times as {@code HH:mm}, like the booking request. */
public record BookingRulesResponse(
        int slotMinutes,
        String defaultStart,
        String defaultEnd,
        int bookingHorizonMonths,
        int fullRefundHoursBefore,
        int lateRefundPercent,
        int checkInOpensMinutesBefore,
        int checkOutGraceMinutes,
        int incidentMaxImages,
        int reminderMinutesBeforeStart,
        List<Integer> reminderMinutesBeforeEnd,
        int bookingLeadMinutes,
        int paymentHoldMinutes,
        int breakMinutes,
        int accessCodeOfflineHoursBefore,
        int accessCodeMinutesBefore,
        int noRefundHoursBefore
) {
    private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HH:mm");

    public static BookingRulesResponse of(BookingRules rules) {
        return new BookingRulesResponse(
                rules.slotMinutes(),
                rules.defaultStart().format(TIME),
                rules.defaultEnd().format(TIME),
                rules.bookingHorizonMonths(),
                rules.fullRefundHoursBefore(),
                rules.lateRefundPercent(),
                rules.checkInOpensMinutesBefore(),
                rules.checkOutGraceMinutes(),
                rules.incidentMaxImages(),
                rules.reminderMinutesBeforeStart(),
                rules.reminderMinutesBeforeEnd(),
                rules.bookingLeadMinutes(),
                rules.paymentHoldMinutes(),
                rules.breakMinutes(),
                rules.accessCodeOfflineHoursBefore(),
                rules.accessCodeMinutesBefore(),
                rules.noRefundHoursBefore()
        );
    }
}
