package com.bcube.bookingservice.service.impl;

import org.springframework.http.HttpStatus;

import org.springframework.web.server.ResponseStatusException;

import com.bcube.security.AuditLog;
import com.bcube.bookingservice.config.BookingRules;
import com.bcube.bookingservice.client.AccessCodeClient;
import com.bcube.bookingservice.client.NotificationClient;
import com.bcube.bookingservice.client.PaymentClient;
import com.bcube.bookingservice.client.StudioClient;
import com.bcube.bookingservice.client.UserClient;
import com.bcube.bookingservice.exception.AccessCodeNotReceivedException;
import com.bcube.bookingservice.exception.BookingDoneException;
import com.bcube.bookingservice.exception.BookingNotFoundException;
import com.bcube.bookingservice.exception.StudioNotFoundException;
import com.bcube.bookingservice.exception.UserNotFoundException;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.entity.BookingStatus;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import com.bcube.security.RequestingUser;
import com.bcube.bookingservice.service.BookingService;
import com.bcube.bookingservice.service.IpAbuseGuardService;
import com.bcube.bookingservice.service.dto.Classes.PaymentIntentDto;
import com.bcube.bookingservice.service.dto.Classes.StudioDto;
import com.bcube.bookingservice.service.dto.Classes.UserDto;
import com.bcube.bookingservice.service.dto.request.AccessRequest;
import com.bcube.bookingservice.service.dto.request.BookStudioRequest;
import com.bcube.bookingservice.service.dto.request.CreatePaymentIntentRequest;
import com.bcube.bookingservice.service.dto.response.BookedSlotResponse;
import com.bcube.bookingservice.service.dto.response.BookingDetailsResponse;
import com.bcube.bookingservice.service.dto.response.AccessCodeResponse;
import com.bcube.bookingservice.service.dto.response.BookingResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.List;
import java.util.Locale;
import java.util.Set;

@Slf4j
@Service
@RequiredArgsConstructor
public class BookingServiceImpl implements BookingService {

    /** Not (yet) gone through: not in the customer's own list. */
    private static final List<BookingStatus> HIDDEN_FROM_CUSTOMER = List.of(BookingStatus.PENDING, BookingStatus.FAILED);

    private static final Set<BookingStatus> BLOCKING_STATUSES = Set.of(
            BookingStatus.CONFIRMED,
            BookingStatus.PENDING,
            BookingStatus.DONE
    );

    // Deliberately narrower than BLOCKING_STATUSES (which also includes DONE, for the unrelated
    // time-slot-overlap check in bookTimeSlot). DONE means the session already happened - that's
    // a closed, historical record, not "still open" from an account-deletion point of view.
    private static final Set<BookingStatus> OPEN_STATUSES = Set.of(
            BookingStatus.CONFIRMED,
            BookingStatus.PENDING
    );

    /** Alert the team when a door code is still missing this long after payment ... */
    static final java.time.Duration ACCESS_ALERT_AFTER = java.time.Duration.ofMinutes(15);
    /** ... or the booking starts within this time. */
    static final java.time.Duration ACCESS_ALERT_BEFORE_START = java.time.Duration.ofHours(2);

    private static final DateTimeFormatter ISO_UTC_FMT = DateTimeFormatter
            .ofPattern("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'")
            .withZone(ZoneOffset.UTC);

    private static final ZoneId DISPLAY_ZONE = ZoneId.of("Europe/Vienna");
    private static final DateTimeFormatter EMAIL_DATE_FMT = DateTimeFormatter
            .ofPattern("dd. MMMM yyyy", Locale.GERMAN)
            .withZone(DISPLAY_ZONE);
    private static final DateTimeFormatter EMAIL_TIME_FMT = DateTimeFormatter
            .ofPattern("HH:mm")
            .withZone(DISPLAY_ZONE);

    // Whitelisted rather than passing the raw query param straight into Sort.by(...) - keeps an
    // arbitrary/typo'd sortBy value from blowing up as a Spring Data PropertyReferenceException.
    private static final Set<String> ALLOWED_SORT_FIELDS = Set.of("startTime", "createdAt", "id");

    private Sort resolveSort(String sortBy, String sortDirection) {
        String field = (sortBy != null && ALLOWED_SORT_FIELDS.contains(sortBy)) ? sortBy : "id";
        Sort.Direction direction = "asc".equalsIgnoreCase(sortDirection)
                ? Sort.Direction.ASC
                : Sort.Direction.DESC;
        return Sort.by(direction, field);
    }

    private final BookingRepository bookingRepository;
    private final UserClient userClient;
    private final StudioClient studioClient;
    private final AccessCodeClient accessCodeClient;
    private final PaymentClient paymentClient;
    private final NotificationClient notificationClient;
    private final IpAbuseGuardService ipAbuseGuardService;
    private final BookingRules bookingRules;
    private final AuditLog auditLog;

    /**
     * Bookings whose missing code is being made right now (the job and a page view could try at
     * once; each new code replaces the previous one on the lock). One replica, so in-process is enough.
     */
    private final java.util.Set<Long> retryingAccess = java.util.concurrent.ConcurrentHashMap.newKeySet();

    private String formatEmailDate(Booking booking) {
        return EMAIL_DATE_FMT.format(booking.getStartTime());
    }

    private String formatEmailTime(Booking booking) {
        return EMAIL_TIME_FMT.format(booking.getStartTime()) + " bis " + EMAIL_TIME_FMT.format(booking.getEndTime()) + " Uhr";
    }

    /**
     * Used by read paths (listing/detail) where the studio may since have been deleted -
     * the frontend already renders that as "Cube gelöscht" (booking.studio?.name ?? ...), so a
     * single stale reference must not 404 the whole list/detail response. Live-workflow paths
     * (booking/cancelling/confirming) still call studioClient.getStudioById directly and are
     * meant to keep throwing, since those require the studio to actually exist.
     */
    private StudioDto getStudioOrNull(Long studioId) {
        try {
            return studioClient.getStudioById(studioId);
        } catch (StudioNotFoundException e) {
            return null;
        }
    }

    @Transactional(readOnly = true)
    @Override
    public Page<BookingResponse> getBookings(
            int page,
            int size,
            Long userId,
            Long studioId,
            String sortBy,
            String sortDirection,
            String token
    ) {
        Pageable pageable = PageRequest.of(
                page,
                size,
                resolveSort(sortBy, sortDirection)
        );

        Page<Booking> bookings;

        if (userId != null && studioId != null) {
            bookings = bookingRepository
                    .findAllByUserIdAndStudioId(userId, studioId, pageable);

        } else if (userId != null) {
            bookings = bookingRepository
                    .findAllByUserId(userId, pageable);

        } else if (studioId != null) {
            bookings = bookingRepository
                    .findAllByStudioId(studioId, pageable);

        } else {
            bookings = bookingRepository.findAll(pageable);
        }

        // ToDo: Bulk import

        return bookings.map(booking -> {
            UserDto user = userClient.getUserById(booking.getUserId(), token);
            StudioDto studio = getStudioOrNull(booking.getStudioId());

            return new BookingResponse(
                    booking.getId(),
                    user,
                    studio,
                    booking.getDate(),
                    booking.getStartTime(),
                    booking.getEndTime(),
                    booking.getStatus(),
                    booking.getCreatedAt(),
                    null,
                    booking.getCheckedInAt(),
                    booking.getCheckedOutAt()
            );
        });
    }

    @Transactional(readOnly = true)
    @Override
    public Page<BookingResponse> getBookingsByUserId(Long userId, int page, int size, Long studioId, String sortBy, String sortDirection, String token, RequestingUser requester) {
        requester.requireSelfOrAdmin(userId);

        if (!userClient.userExists(userId, token)) {
            throw new UserNotFoundException("User mit ID " + userId + " nicht gefunden");
        }

        Pageable pageable = PageRequest.of(page, size, resolveSort(sortBy, sortDirection));
        Page<Booking> bookings;

        if (requester.admin()) {
            bookings = studioId != null
                    ? bookingRepository.findAllByUserIdAndStudioId(userId, studioId, pageable)
                    : bookingRepository.findAllByUserId(userId, pageable);
        } else {
            // Customers see a booking once it went through: not while it awaits payment, nor after
            // the payment failed or ran out (admins see every state).
            bookings = studioId != null
                    ? bookingRepository.findAllByUserIdAndStudioIdAndStatusNotIn(userId, studioId, HIDDEN_FROM_CUSTOMER, pageable)
                    : bookingRepository.findAllByUserIdAndStatusNotIn(userId, HIDDEN_FROM_CUSTOMER, pageable);
        }

        return bookings.map(booking -> {
            UserDto user = userClient.getUserById(booking.getUserId(), token);
            StudioDto studio = getStudioOrNull(booking.getStudioId());

            return new BookingResponse(
                    booking.getId(),
                    user,
                    studio,
                    booking.getDate(),
                    booking.getStartTime(),
                    booking.getEndTime(),
                    booking.getStatus(),
                    booking.getCreatedAt(),
                    null,
                    booking.getCheckedInAt(),
                    booking.getCheckedOutAt()
            );
        });
    }

    @Override
    public List<BookedSlotResponse> getBookedSlotsByStudioId(long studioId) {
        if (!studioClient.studioExists(studioId)) {
            throw new StudioNotFoundException("Studio mit ID " + studioId + " nicht gefunden");
        }

        return bookingRepository.findAllByStudioId(studioId).stream()
                .filter(booking -> BLOCKING_STATUSES.contains(booking.getStatus()))
                .map(booking -> new BookedSlotResponse(booking.getDate(), booking.getStartTime(), booking.getEndTime(), booking.getStatus()))
                .toList();
    }

    @Override
    public BookingDetailsResponse getBookingById(Long bookingId, String token, RequestingUser requester) {
        Booking booking = bookingRepository.findById(bookingId)
                .orElseThrow(() -> new BookingNotFoundException("Buchung mit ID " + bookingId + " nicht gefunden"));
        requester.requireSelfOrAdmin(booking.getUserId());

        UserDto user = userClient.getUserById(booking.getUserId(), token);
        StudioDto studio = getStudioOrNull(booking.getStudioId());

        // A PENDING (awaiting payment) or FAILED booking has no access code yet - only
        // CONFIRMED/DONE bookings actually had Nuki access granted. Customers see it from
        // accessCodeVisibleFrom on (or once checked in); admins always.
        // The app may keep it on the phone earlier (no signal at the door), still showing it
        // only from then on.
        String accessCode = null;
        String offlineAccessCode = null;
        Instant codeValidFrom = null;
        Instant codeValidUntil = null;
        boolean codeVisible = requester.admin() || booking.getCheckedInAt() != null
                || (booking.getStatus() == BookingStatus.CONFIRMED
                && !Instant.now().isBefore(bookingRules.accessCodeVisibleFrom(booking.getStartTime())));
        boolean accessPending = booking.getAccessPendingSince() != null;
        boolean codeNeededSoon = codeVisible || (booking.getStatus() == BookingStatus.CONFIRMED
                && !Instant.now().isBefore(bookingRules.accessCodeOfflineFrom(booking.getStartTime())));
        if (accessPending && codeNeededSoon) {
            // The code is needed soon (maybe someone is at the door): try once more right now.
            // Earlier, the job's tries every two minutes are enough; no page view waits for Nuki.
            accessPending = !retryAccessCode(booking, Instant.now()) && booking.getStatus() == BookingStatus.CONFIRMED;
        }
        boolean offlineCopy = !codeVisible && booking.getStatus() == BookingStatus.CONFIRMED
                && !Instant.now().isBefore(bookingRules.accessCodeOfflineFrom(booking.getStartTime()));
        if ((codeVisible || offlineCopy) && (booking.getStatus() == BookingStatus.CONFIRMED || booking.getStatus() == BookingStatus.DONE)) {
            // None: revoked, or the booking is long over - nothing to show, not an error.
            AccessCodeResponse accessCodeResponse = accessCodeClient.getAccessCode(bookingId);
            if (accessCodeResponse != null) {
                if (codeVisible) {
                    accessCode = accessCodeResponse.getAccessCode();
                } else {
                    offlineAccessCode = accessCodeResponse.getAccessCode();
                }
                codeValidFrom = accessCodeResponse.getValidFrom();
                codeValidUntil = accessCodeResponse.getValidUntil();
            }
        }

        return new BookingDetailsResponse(
                booking.getId(),
                user,
                studio,
                booking.getDate(),
                booking.getStartTime(),
                booking.getEndTime(),
                booking.getStatus(),
                booking.getCreatedAt(),
                accessCode,
                null,
                null,
                booking.getCheckedInAt(),
                booking.getCheckedOutAt(),
                bookingRules.checkInOpensAt(booking.getStartTime()),
                codeValidFrom,
                codeValidUntil,
                // Needed before the check-in (finding the door), so not tied to the code.
                booking.getStatus() == BookingStatus.CONFIRMED || booking.getStatus() == BookingStatus.DONE
                        ? studioClient.getAccessInstructions(booking.getStudioId()) : null,
                offlineAccessCode,
                accessPending,
                bookingRules.accessCodeVisibleFrom(booking.getStartTime()),
                booking.getDoorEntryAt()
        );
    }

    @Override
    public BookingResponse stornoBooking(Long bookingId, String ipAddress, String token, RequestingUser requester) {
        Booking booking = bookingRepository.findById(bookingId)
                .orElseThrow(() -> new BookingNotFoundException("Buchung mit ID " + bookingId + " nicht gefunden"));
        requester.requireSelfOrAdmin(booking.getUserId());

        if (booking.getStatus() == BookingStatus.CANCELLED) {
            throw new IllegalArgumentException("Diese Buchung ist bereits storniert");
        }
        if (booking.getStatus() == BookingStatus.FAILED) {
            throw new IllegalArgumentException("Diese Buchung ist nicht zustande gekommen");
        }
        if (booking.getStatus() == BookingStatus.DONE) {
            throw new BookingDoneException("Buchung mit ID " + bookingId + " wurde bereits durchgeführt");
        }

        if (isFinished(booking, Instant.now())) {
            booking.setStatus(BookingStatus.DONE);
            bookingRepository.save(booking);
            throw new BookingDoneException(
                    "Buchung mit ID " + bookingId + " wurde bereits durchgeführt"
            );
        }

        // After the check-in the customer has the door code: no storno (and no refund) any more.
        if (booking.getCheckedInAt() != null) {
            throw new BookingDoneException("Nach dem Einchecken kann die Buchung nicht mehr storniert werden");
        }

        if (hasStarted(booking, Instant.now())) {
            throw new BookingDoneException(
                    "Buchung mit ID " + bookingId + " hat bereits gestartet"
            );
        }

        BookingStatus previousStatus = booking.getStatus();

        // Only if nothing happened meanwhile (a check-in, the payment arriving): never overwrite it.
        if (bookingRepository.changeStatusIfUnchanged(bookingId, previousStatus, BookingStatus.CANCELLED) == 0) {
            throw new org.springframework.web.server.ResponseStatusException(org.springframework.http.HttpStatus.CONFLICT,
                    "Die Buchung hat sich gerade geändert. Bitte lade sie neu und versuche es noch einmal.");
        }
        booking.setStatus(BookingStatus.CANCELLED);

        UserDto user = userClient.getUserById(booking.getUserId(), token);
        StudioDto studio = studioClient.getStudioById(booking.getStudioId());
        String abuseWarning = null;

        if (previousStatus == BookingStatus.PENDING) {
            // Leaving the payment step: not a real cancellation (no mail, not counted as abuse).
            // payment-service stops the payment and gives a voucher back.
            cancelPaymentQuietly(bookingId);
        } else {
            // An admin cancelling someone's booking (e.g. the cube is broken): full refund, and it
            // does not count against the admin's IP address.
            boolean byAdmin = requester.admin() && !requester.userId().equals(booking.getUserId());
            if (!byAdmin) {
                abuseWarning = ipAbuseGuardService.recordCancellationAndEvaluate(ipAddress);
            }
            accessCodeClient.deleteAccessCode(bookingId);
            int refundPercent = byAdmin ? 100 : bookingRules.refundPercent(booking.getStartTime(), Instant.now());
            if (refundPercent > 0) {
                refundIfPaid(booking, refundPercent);
            }

            // The mail must not promise a full refund when only part goes back (AGB §4).
            String refundNote = byAdmin
                    ? "Die Buchung wurde von bcube storniert. Eine bereits erfolgte Zahlung wird vollständig rückerstattet."
                    : refundPercent >= 100
                    ? "Eine bereits erfolgte Zahlung wird automatisch rückerstattet."
                    : refundPercent > 0
                    ? "Wegen der kurzfristigen Stornierung wird eine bereits erfolgte Zahlung nur anteilig rückerstattet. Den Betrag findest du in der Rückerstattungs-Mail."
                    : "Wegen der sehr kurzfristigen Stornierung wird nichts rückerstattet.";
            notificationClient.sendBookingCancelled(
                    user.getEmail(), user.getFirstName(), studio.getName(),
                    formatEmailDate(booking), formatEmailTime(booking), refundNote
            );
            if (byAdmin) {
                auditLog.record("BOOKING_CANCELLED", "BOOKING", booking.getId(),
                        "Buchung #" + booking.getId() + " von " + user.getEmail() + " storniert (volle Rückerstattung)");
            }
        }

        return new BookingResponse(
                booking.getId(),
                user,
                studio,
                booking.getDate(),
                booking.getStartTime(),
                booking.getEndTime(),
                booking.getStatus(),
                booking.getCreatedAt(),
                abuseWarning,
                booking.getCheckedInAt(),
                booking.getCheckedOutAt()
        );
    }

    /**
     * Refunds this percentage of the payment (a no-op server-side for FREE, voucher-covered
     * payments). Refund failures are logged but never block the storno itself - the booking is
     * cancelled and access revoked either way, same tradeoff already accepted for
     * accessCodeClient.deleteAccessCode failures.
     */
    private void refundIfPaid(Booking booking, int refundPercentage) {
        try {
            paymentClient.refund(booking.getId(), refundPercentage);
        } catch (Exception e) {
            log.error("Rückerstattung für Buchung {} fehlgeschlagen: {}", booking.getId(), e.getMessage(), e);
            // The storno stands; the money must go back by hand.
            StudioDto studio = getStudioOrNull(booking.getStudioId());
            notificationClient.sendOpsAlert("REFUND_FAILED", booking.getId(), studio == null ? null : studio.getName(),
                    formatEmailDate(booking) + ", " + formatEmailTime(booking), refundPercentage + " %: " + e.getMessage());
        }
    }

    /** Stops an unpaid booking's payment and gives its voucher back; failures are only logged. */
    private void cancelPaymentQuietly(Long bookingId) {
        try {
            paymentClient.cancelPayment(bookingId);
        } catch (Exception e) {
            log.error("Zahlung für Buchung {} konnte nicht abgebrochen werden: {}", bookingId, e.getMessage(), e);
        }
    }

    /**
     * Before an admin deletes a cube: every open booking of it is cancelled - unpaid ones stop
     * their payment, paid ones lose their door code, are refunded in full and their customer gets
     * a mail. Unlike stornoBooking there is no timing guard (the cube goes away either way). Past
     * bookings, with their incidents, stay as history (shown as "Cube gelöscht"). One booking's
     * cleanup failing doesn't block the rest.
     */
    @Override
    @Transactional
    public void deleteAllBookingsForStudio(Long studioId, String token) {
        StudioDto studio = getStudioOrNull(studioId);

        for (Booking booking : bookingRepository.findAllByStudioId(studioId)) {
            BookingStatus previousStatus = booking.getStatus();
            if (previousStatus != BookingStatus.CONFIRMED && previousStatus != BookingStatus.PENDING) {
                continue;
            }
            booking.setStatus(BookingStatus.CANCELLED);
            bookingRepository.save(booking);

            if (previousStatus == BookingStatus.PENDING) {
                cancelPaymentQuietly(booking.getId());
                continue;
            }
            try {
                accessCodeClient.deleteAccessCode(booking.getId());
            } catch (Exception e) {
                log.error("Zutrittscode-Löschung für Buchung {} (Cube-Löschung) fehlgeschlagen: {}",
                        booking.getId(), e.getMessage(), e);
            }
            refundIfPaid(booking, 100);
            try {
                UserDto user = userClient.getUserByIdAsService(booking.getUserId());
                if (user != null) {
                    notificationClient.sendBookingCancelled(
                            user.getEmail(), user.getFirstName(), studio != null ? studio.getName() : "bcube",
                            formatEmailDate(booking), formatEmailTime(booking),
                            "Der Cube steht nicht mehr zur Verfügung. Eine bereits erfolgte Zahlung wird vollständig rückerstattet."
                    );
                }
            } catch (Exception e) {
                log.error("Storno-Mail für Buchung {} (Cube-Löschung) fehlgeschlagen: {}", booking.getId(), e.getMessage(), e);
            }
        }
    }

    @Override
    @Transactional
    public void moveStudioToSmartlock(Long studioId, Long smartlockId) {
        Instant now = Instant.now();
        for (Booking booking : bookingRepository.findAllByStudioId(studioId)) {
            boolean open = booking.getStatus() == BookingStatus.PENDING || booking.getStatus() == BookingStatus.CONFIRMED;
            if (!open || !booking.getEndTime().isAfter(now) || smartlockId.equals(booking.getSmartlockId())) {
                continue;
            }
            booking.setSmartlockId(smartlockId);
            bookingRepository.save(booking);
            if (booking.getStatus() != BookingStatus.CONFIRMED) {
                continue; // an unpaid booking gets its code on the new lock when it is paid
            }
            // A new code on the new lock (access-service revokes the old one); a booking already
            // running gets it from now on.
            Instant validFrom = accessValidFrom(booking, now);
            try {
                accessCodeClient.generateAccessCode(new AccessRequest(
                        booking.getId(), smartlockId, ISO_UTC_FMT.format(validFrom), ISO_UTC_FMT.format(booking.getEndTime())));
            } catch (Exception e) {
                log.error("Neuer Zutrittscode für Buchung {} (Schlosswechsel) fehlgeschlagen, wird nachgeholt: {}", booking.getId(), e.getMessage(), e);
                booking.setAccessPendingSince(now);
                bookingRepository.save(booking);
            }
            // The mailed code no longer works: mail the new one (AccessCodeMail job).
            if (booking.getCodeMailSentAt() != null) {
                booking.setCodeMailSentAt(null);
                bookingRepository.save(booking);
            }
        }
    }

    @Override
    public boolean hasOpenBookings(Long userId, RequestingUser requester) {
        requester.requireSelfOrAdmin(userId);
        return bookingRepository.existsByUserIdAndStatusIn(userId, OPEN_STATUSES);
    }

    @Transactional
    @Override
    public BookingDetailsResponse bookTimeSlot(BookStudioRequest bookStudioRequest, String ipAddress, String token, RequestingUser requester) {
        requester.requireSelfOrAdmin(bookStudioRequest.getUserID());
        ipAbuseGuardService.assertNotBanned(ipAddress);
        if (!requester.admin()) {
            // Booking mails must reach the person who books: e-mail sign-ups confirm their address first.
            UserDto booker = userClient.getUserById(bookStudioRequest.getUserID(), token);
            if (booker != null && Boolean.FALSE.equals(booker.getEmailVerified())) {
                throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Bitte bestätige zuerst deine E-Mail-Adresse");
            }
        }

        StudioDto studio = studioClient.getStudioById(bookStudioRequest.getStudioID());
        if (studio != null && studio.getSmartlockId() == null) {
            throw new IllegalArgumentException("Dieser Cube ist noch nicht buchbar");
        }
        if (!studio.isActive()) {
            throw new IllegalArgumentException("Dieser Cube ist derzeit nicht buchbar");
        }

        // One booking of this cube at a time, until the commit (see lockStudioForBooking).
        bookingRepository.lockStudioForBooking(bookStudioRequest.getStudioID());
        Booking booking = createBookingEntity(bookStudioRequest, studio);
        ipAbuseGuardService.recordBooking(ipAddress);

        BigDecimal durationHours = BigDecimal.valueOf(Duration.between(booking.getStartTime(), booking.getEndTime()).toMinutes())
                .divide(BigDecimal.valueOf(60), 2, RoundingMode.HALF_UP);

        CreatePaymentIntentRequest paymentRequest = new CreatePaymentIntentRequest(
                booking.getId(),
                booking.getUserId(),
                booking.getStudioId(),
                studio.getHourlyRateCents(),
                durationHours,
                "eur",
                studio.getName(),
                booking.getDate(),
                bookStudioRequest.getVoucherCode()
        );

        // If payment-service itself is unreachable, this throws and the @Transactional method
        // rolls back the whole booking - the slot becomes free again rather than staying stuck
        // as an unpayable PENDING row. No silent fallback to granting access either way.
        PaymentIntentDto paymentIntent = paymentClient.createPaymentIntent(paymentRequest);

        try {
            return respondToNewBooking(booking, studio, paymentIntent, token);
        } catch (RuntimeException e) {
            // The booking rolls back, but payment-service already holds a payment (and maybe a
            // redeemed voucher) for it: stop that, so the voucher is not used up.
            cancelPaymentQuietly(booking.getId());
            throw e;
        }
    }

    private BookingDetailsResponse respondToNewBooking(Booking booking, StudioDto studio, PaymentIntentDto paymentIntent, String token) {
        UserDto user = userClient.getUserById(booking.getUserId(), token);

        if ("FREE".equals(paymentIntent.getStatus())) {
            grantAccessAndConfirm(booking);
            // The code follows by mail shortly before the start, not right after booking.
            return new BookingDetailsResponse(
                    booking.getId(),
                    user,
                    studio,
                    booking.getDate(),
                    booking.getStartTime(),
                    booking.getEndTime(),
                    booking.getStatus(),
                    booking.getCreatedAt(),
                    null,
                    null,
                    0,
                    null,
                    null,
                    bookingRules.checkInOpensAt(booking.getStartTime()),
                    null,
                    null,
                    studioClient.getAccessInstructions(booking.getStudioId()),
                    null,
                    booking.getAccessPendingSince() != null,
                    bookingRules.accessCodeVisibleFrom(booking.getStartTime()),
                booking.getDoorEntryAt()
            );
        }

        return new BookingDetailsResponse(
                booking.getId(),
                user,
                studio,
                booking.getDate(),
                booking.getStartTime(),
                booking.getEndTime(),
                booking.getStatus(),
                booking.getCreatedAt(),
                null,
                paymentIntent.getClientSecret(),
                paymentIntent.getFinalAmountCents(),
                null,
                null,
                bookingRules.checkInOpensAt(booking.getStartTime()),
                null,
                null,
                null,
                null,
                booking.getAccessPendingSince() != null,
                bookingRules.accessCodeVisibleFrom(booking.getStartTime()),
            booking.getDoorEntryAt()
        );
    }

    /**
     * Grants Nuki access and moves the booking to CONFIRMED - shared by the synchronous
     * FREE (voucher-covered) path and the async webhook-driven SUCCEEDED path. Fixes the
     * previous bug where the status change was set but never persisted.
     */
    /** The door code works from the check-in on (never in the past: Nuki needs a future start). */
    private Instant accessValidFrom(Booking booking, Instant now) {
        Instant from = bookingRules.accessValidFrom(booking.getStartTime());
        return from.isAfter(now.plusSeconds(60)) ? from : now.plusSeconds(60);
    }

    private String grantAccessAndConfirm(Booking booking) {
        AccessRequest request = new AccessRequest(
                booking.getId(),
                booking.getSmartlockId(),
                ISO_UTC_FMT.format(accessValidFrom(booking, Instant.now())),
                ISO_UTC_FMT.format(booking.getEndTime())
        );

        // Nuki briefly unreachable must not cost the customer the booking they paid for: confirm it
        // anyway and put the code on the lock later (AccessCodeRetryService; the team is alerted).
        String code = null;
        try {
            AccessCodeResponse accessCodeResponse = accessCodeClient.generateAccessCode(request);
            if (accessCodeResponse == null) {
                throw new AccessCodeNotReceivedException("Zutrittscode konnte nicht erstellt werden");
            }
            code = accessCodeResponse.getAccessCode();
        } catch (RuntimeException e) {
            log.warn("Buchung {}: Zutrittscode vorerst nicht erstellt, wird nachgeholt: {}", booking.getId(), e.getMessage());
            booking.setAccessPendingSince(Instant.now());
        }

        booking.setStatus(BookingStatus.CONFIRMED);
        bookingRepository.save(booking);

        // The booking stands even if the mail fails (the door code already exists in Nuki).
        try {
            // As a service: on the webhook path there is no user token.
            UserDto user = userClient.getUserByIdAsService(booking.getUserId());
            StudioDto studio = studioClient.getStudioById(booking.getStudioId());
            notificationClient.sendBookingConfirmed(
                    user.getEmail(), user.getFirstName(), studio.getName(),
                    formatEmailDate(booking), formatEmailTime(booking)
            );
        } catch (Exception e) {
            log.error("Bestätigungs-Mail für Buchung {} fehlgeschlagen: {}", booking.getId(), e.getMessage(), e);
        }

        return code;
    }

    /**
     * One more try to put a confirmed booking's missing door code on the lock. If it still fails,
     * the team gets one alert once the code has been missing for a while or the start is near.
     *
     * @return whether the code is on the lock now
     */
    @Override
    public boolean retryAccessCode(Booking given, Instant now) {
        if (!retryingAccess.add(given.getId())) {
            return false; // already being made
        }
        try {
            return retryAccessCodeNow(given, now);
        } finally {
            retryingAccess.remove(given.getId());
        }
    }

    private boolean retryAccessCodeNow(Booking given, Instant now) {
        // Fresh from the database: the caller's copy may be minutes old (the job) and a storno or
        // check-in may have happened since. Only the access columns are written, never the whole
        // booking, so such a change is never overwritten.
        Booking booking = bookingRepository.findById(given.getId()).orElse(null);
        if (booking == null || booking.getAccessPendingSince() == null) {
            return true;
        }
        if (booking.getStatus() != BookingStatus.CONFIRMED || !now.isBefore(booking.getEndTime())) {
            bookingRepository.clearAccessPending(booking.getId());
            return false;
        }
        try {
            AccessCodeResponse response = accessCodeClient.generateAccessCode(new AccessRequest(
                    booking.getId(), booking.getSmartlockId(),
                    ISO_UTC_FMT.format(accessValidFrom(booking, now)), ISO_UTC_FMT.format(booking.getEndTime())));
            if (response == null) {
                throw new AccessCodeNotReceivedException("Zutrittscode konnte nicht erstellt werden");
            }
        } catch (RuntimeException e) {
            boolean longMissing = !now.isBefore(booking.getAccessPendingSince().plus(ACCESS_ALERT_AFTER));
            boolean startNear = !now.isBefore(booking.getStartTime().minus(ACCESS_ALERT_BEFORE_START));
            if (booking.getAccessAlertSentAt() == null && (longMissing || startNear)) {
                StudioDto studio = getStudioOrNull(booking.getStudioId());
                notificationClient.sendOpsAlert("ACCESS_CODE_MISSING", booking.getId(),
                        studio == null ? null : studio.getName(),
                        formatEmailDate(booking) + ", " + formatEmailTime(booking), e.getMessage());
                bookingRepository.markAccessAlertSent(booking.getId(), now);
            }
            log.warn("Buchung {}: Zutrittscode weiter nicht erstellt: {}", booking.getId(), e.getMessage());
            return false;
        }
        bookingRepository.clearAccessPending(booking.getId());
        // Cancelled while the code was being made: its storno found no code to remove, so remove it here.
        boolean stillConfirmed = bookingRepository.findById(booking.getId())
                .map(current -> current.getStatus() == BookingStatus.CONFIRMED).orElse(false);
        if (!stillConfirmed) {
            accessCodeClient.deleteAccessCode(booking.getId());
            log.info("Buchung {}: während des Nachholens storniert, Code wieder entfernt", booking.getId());
            return false;
        }
        log.info("Buchung {}: Zutrittscode nachgeholt", booking.getId());
        return true;
    }

    /**
     * Returns whether the booking is (now) confirmed. A payment that succeeds for a booking that
     * is no longer waiting for it (its hold expired, it was cancelled) or whose door code cannot be
     * created any more is not confirmed: payment-service then refunds it in full. Idempotent for
     * redelivered webhooks.
     */
    @Override
    @Transactional
    public boolean updatePaymentStatus(Long bookingId, String status) {
        Booking booking = bookingRepository.findByIdForUpdate(bookingId)
                .orElseThrow(() -> new BookingNotFoundException("Buchung mit ID " + bookingId + " nicht gefunden"));

        if (booking.getStatus() != BookingStatus.PENDING) {
            log.debug("Payment-status callback for booking {} already in status {}", bookingId, booking.getStatus());
            return booking.getStatus() == BookingStatus.CONFIRMED || booking.getStatus() == BookingStatus.DONE;
        }

        if ("SUCCEEDED".equals(status)) {
            try {
                grantAccessAndConfirm(booking);
                return true;
            } catch (RuntimeException e) {
                log.error("Buchung {} bezahlt, aber kein Zutrittscode: {}", bookingId, e.getMessage(), e);
            }
        }
        booking.setStatus(BookingStatus.FAILED);
        bookingRepository.save(booking);
        return false;
    }

    @Override
    @Transactional
    public boolean expireUnpaidBooking(Long bookingId) {
        Booking booking = bookingRepository.findByIdForUpdate(bookingId).orElse(null);
        if (booking == null || booking.getStatus() != BookingStatus.PENDING) {
            return false;
        }
        booking.setStatus(BookingStatus.FAILED);
        bookingRepository.save(booking);
        return true;
    }

    /**
     * The smartlock comes from the studio, never from the request: the access code is issued for
     * this lock, so a client must not be able to pick another cube's lock.
     */
    public Booking createBookingEntity(BookStudioRequest bookStudioRequest, StudioDto studio) {
        LocalDate date;
        LocalDateTime start;
        LocalDateTime end;

        try {
        DateTimeFormatter dateFormatter = DateTimeFormatter.ofPattern("dd.MM.yyyy");
        date = LocalDate.parse(bookStudioRequest.getDate(), dateFormatter);

        String dateWithDashes = date.format(DateTimeFormatter.ofPattern("dd-MM-yyyy"));
        String startDateTimeString = dateWithDashes + "T" + bookStudioRequest.getStartTime() + ":00.000Z";// z. B. "07-07-2025T13:15:00.000Z"
        String endDateTimeString = dateWithDashes + "T" + bookStudioRequest.getEndTime() + ":00.000Z";

        DateTimeFormatter formatter = DateTimeFormatter.ofPattern("dd-MM-yyyy'T'HH:mm:ss.SSS'Z'");
        start = LocalDateTime.parse(startDateTimeString, formatter);
        end = LocalDateTime.parse(endDateTimeString, formatter);
        } catch (DateTimeParseException e) {
            throw new IllegalArgumentException("Datum oder Uhrzeit ist ungültig formatiert");
        }

        Instant startTime = start.atZone(ZoneId.of("Europe/Vienna")).toInstant();
        Instant endTime = end.atZone(ZoneId.of("Europe/Vienna")).toInstant();
        Instant now = Instant.now();

        if (!endTime.isAfter(startTime)) {
            throw new IllegalArgumentException("Das Ende muss nach dem Beginn liegen");
        }
        if (!bookingRules.isOnGrid(start.toLocalTime()) || !bookingRules.isOnGrid(end.toLocalTime())) {
            throw new IllegalArgumentException(
                    "Beginn und Ende müssen auf " + bookingRules.slotMinutes() + " Minuten genau liegen");
        }
        if (date.isAfter(LocalDate.now(ZoneId.of("Europe/Vienna")).plusMonths(bookingRules.bookingHorizonMonths()))) {
            throw new IllegalArgumentException(
                    "Buchungen sind höchstens " + bookingRules.bookingHorizonMonths() + " Monate im Voraus möglich");
        }

        if (startTime.isBefore(bookingRules.earliestStart(now))) {
            throw new IllegalArgumentException(
                    "Buchungen sind bis spätestens " + bookingRules.bookingLeadMinutes() + " Minuten vor Beginn möglich");
        }

        // Between two bookings of a cube there is a break (cleaning, handover).
        Duration gap = Duration.ofMinutes(bookingRules.breakMinutes());
        boolean overlapsWithActiveBooking = !bookingRepository.findAllByStudioIdAndStatusInAndStartTimeBeforeAndEndTimeAfter(
                bookStudioRequest.getStudioID(), BLOCKING_STATUSES, endTime.plus(gap), startTime.minus(gap)
        ).isEmpty();

        if (overlapsWithActiveBooking) {
            throw new IllegalArgumentException(bookingRules.breakMinutes() > 0
                    ? "Der gewählte Zeitraum überschneidet sich mit einer bestehenden Buchung oder der Pause von "
                            + bookingRules.breakMinutes() + " Minuten davor oder danach"
                    : "Der gewählte Zeitraum überschneidet sich mit einer bestehenden Buchung");
        }

        Booking booking = Booking.builder()
                .userId(bookStudioRequest.getUserID())
                .studioId(bookStudioRequest.getStudioID())
                .smartlockId(studio.getSmartlockId())
                .date(date)
                .startTime(startTime)
                .endTime(endTime)
                .status(BookingStatus.PENDING)
                .build();

        return bookingRepository.save(booking);
    }

    boolean isFinished(Booking booking, Instant now) {
        return now.isAfter(booking.getEndTime());
    }

    boolean hasStarted(Booking booking, Instant now) {
        return !now.isBefore(booking.getStartTime());
    }
}
