package com.bcube.bookingservice.service.impl;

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

    private String formatEmailDate(Booking booking) {
        return EMAIL_DATE_FMT.format(booking.getStartTime());
    }

    private String formatEmailTime(Booking booking) {
        return EMAIL_TIME_FMT.format(booking.getStartTime()) + "–" + EMAIL_TIME_FMT.format(booking.getEndTime()) + " Uhr";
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

        if (studioId != null) {
            bookings = bookingRepository.findAllByUserIdAndStudioId(userId, studioId, pageable);
        } else {
            bookings = bookingRepository.findAllByUserId(userId, pageable);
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
        // CONFIRMED/DONE bookings actually had Nuki access granted. Customers see it only after
        // their check-in (the condition report comes first); admins always.
        String accessCode = null;
        boolean codeVisible = requester.admin() || booking.getCheckedInAt() != null;
        if (codeVisible && (booking.getStatus() == BookingStatus.CONFIRMED || booking.getStatus() == BookingStatus.DONE)) {
            AccessCodeResponse accessCodeResponse = accessCodeClient.getAccessCode(bookingId);
            if (accessCodeResponse == null) {
                throw new AccessCodeNotReceivedException("Zutrittscode konnte nicht erstellt werden");
            }
            accessCode = accessCodeResponse.getAccessCode();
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
                bookingRules.checkInOpensAt(booking.getStartTime())
        );
    }

    @Override
    public BookingResponse stornoBooking(Long bookingId, String ipAddress, String token, RequestingUser requester) {
        Booking booking = bookingRepository.findById(bookingId)
                .orElseThrow(() -> new BookingNotFoundException("Buchung mit ID " + bookingId + " nicht gefunden"));
        requester.requireSelfOrAdmin(booking.getUserId());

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

        booking.setStatus(BookingStatus.CANCELLED);
        bookingRepository.save(booking);
        String abuseWarning = ipAbuseGuardService.recordCancellationAndEvaluate(ipAddress);
        accessCodeClient.deleteAccessCode(bookingId);

        if (previousStatus == BookingStatus.CONFIRMED) {
            refundIfPaid(booking);
        }

        UserDto user = userClient.getUserById(booking.getUserId(), token);
        StudioDto studio = studioClient.getStudioById(booking.getStudioId());

        String refundNote = previousStatus == BookingStatus.CONFIRMED
                ? "Eine bereits erfolgte Zahlung wird automatisch rückerstattet."
                : null;
        notificationClient.sendBookingCancelled(
                user.getEmail(), user.getFirstName(), studio.getName(),
                formatEmailDate(booking), formatEmailTime(booking), refundNote
        );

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
     * Refund per {@link BookingRules#refundPercent} (by default 100% from 24h before the start,
     * otherwise 50%). A no-op server-side
     * for FREE (voucher-covered) payments. Refund failures are logged but never block the
     * storno itself - the booking is cancelled and access revoked either way, same tradeoff
     * already accepted for accessCodeClient.deleteAccessCode failures.
     */
    private void refundIfPaid(Booking booking) {
        int refundPercentage = bookingRules.refundPercent(booking.getStartTime(), Instant.now());

        try {
            paymentClient.refund(booking.getId(), refundPercentage);
        } catch (Exception e) {
            log.error("Rückerstattung für Buchung {} fehlgeschlagen: {}", booking.getId(), e.getMessage(), e);
        }
    }

    /**
     * Runs the same cleanup stornoBooking does (Nuki revoke + refund where money was actually
     * captured) for every non-terminal booking on a studio, then hard-deletes all its bookings -
     * used when an admin deletes the studio itself. Unlike stornoBooking, this does NOT refuse
     * to touch already-started/finished bookings (isFinished/hasStarted guard rails exist only
     * to stop a *user* from cancelling a booking that's already happening - an admin deleting the
     * studio has to clean up regardless of timing), and DONE bookings are left un-refunded on
     * purpose (the session already happened; only their booking row gets removed). A single
     * booking's cleanup failing doesn't block the rest - the studio is being deleted either way,
     * so best-effort cleanup plus a hard delete beats leaving some bookings behind entirely.
     */
    @Override
    @Transactional
    public void deleteAllBookingsForStudio(Long studioId, String token) {
        List<Booking> bookings = bookingRepository.findAllByStudioId(studioId);

        for (Booking booking : bookings) {
            if (booking.getStatus() == BookingStatus.CONFIRMED || booking.getStatus() == BookingStatus.PENDING) {
                try {
                    accessCodeClient.deleteAccessCode(booking.getId());
                } catch (Exception e) {
                    log.error("Zutrittscode-Löschung für Buchung {} (Cube-Löschung) fehlgeschlagen: {}",
                            booking.getId(), e.getMessage(), e);
                }

                if (booking.getStatus() == BookingStatus.CONFIRMED) {
                    refundIfPaid(booking);
                }
            }
        }

        bookingRepository.deleteAll(bookings);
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

        StudioDto studio = studioClient.getStudioById(bookStudioRequest.getStudioID());
        if (!studio.isActive()) {
            throw new IllegalArgumentException("Dieser Cube ist derzeit nicht buchbar");
        }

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
        PaymentIntentDto paymentIntent = paymentClient.createPaymentIntent(paymentRequest, token);

        UserDto user = userClient.getUserById(booking.getUserId(), token);

        if ("FREE".equals(paymentIntent.getStatus())) {
            grantAccessAndConfirm(booking);
            // The code is shown at the check-in, not right after booking.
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
                    bookingRules.checkInOpensAt(booking.getStartTime())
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
                bookingRules.checkInOpensAt(booking.getStartTime())
        );
    }

    /**
     * Grants Nuki access and moves the booking to CONFIRMED - shared by the synchronous
     * FREE (voucher-covered) path and the async webhook-driven SUCCEEDED path. Fixes the
     * previous bug where the status change was set but never persisted.
     */
    private String grantAccessAndConfirm(Booking booking) {
        AccessRequest request = new AccessRequest(
                booking.getId(),
                booking.getSmartlockId(),
                ISO_UTC_FMT.format(booking.getStartTime()),
                ISO_UTC_FMT.format(booking.getEndTime())
        );

        AccessCodeResponse accessCodeResponse = accessCodeClient.generateAccessCode(request);
        if (accessCodeResponse == null) {
            throw new AccessCodeNotReceivedException("Zutrittscode konnte nicht erstellt werden");
        }

        booking.setStatus(BookingStatus.CONFIRMED);
        bookingRepository.save(booking);

        // As a service: on the webhook path there is no user token.
        UserDto user = userClient.getUserByIdAsService(booking.getUserId());
        StudioDto studio = studioClient.getStudioById(booking.getStudioId());
        notificationClient.sendBookingConfirmed(
                user.getEmail(), user.getFirstName(), studio.getName(),
                formatEmailDate(booking), formatEmailTime(booking)
        );

        return accessCodeResponse.getAccessCode();
    }

    @Override
    @Transactional
    public void updatePaymentStatus(Long bookingId, String status) {
        Booking booking = bookingRepository.findById(bookingId)
                .orElseThrow(() -> new BookingNotFoundException("Buchung mit ID " + bookingId + " nicht gefunden"));

        if (booking.getStatus() != BookingStatus.PENDING) {
            // Already finalized - Stripe may redeliver the same webhook event, or the
            // BookingStatusMaintenanceService already flipped this to FAILED. No-op either way.
            log.debug("Ignoring payment-status callback for booking {} already in status {}", bookingId, booking.getStatus());
            return;
        }

        if ("SUCCEEDED".equals(status)) {
            grantAccessAndConfirm(booking);
        } else {
            booking.setStatus(BookingStatus.FAILED);
            bookingRepository.save(booking);
        }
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

        if (now.isAfter(endTime)) {
            throw new IllegalArgumentException("End time is after the current time");
        }

        List<Booking> dayBookings = bookingRepository.findAllByStudioIdAndDate(
                bookStudioRequest.getStudioID(),
                date
        );

        boolean overlapsWithActiveBooking = dayBookings.stream()
                .filter(existing -> BLOCKING_STATUSES.contains(existing.getStatus()))
                .anyMatch(existing ->
                        startTime.isBefore(existing.getEndTime()) &&
                        endTime.isAfter(existing.getStartTime())
                );

        if (overlapsWithActiveBooking) {
            throw new IllegalArgumentException("Der gewählte Zeitraum überschneidet sich mit einer bestehenden Buchung");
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
