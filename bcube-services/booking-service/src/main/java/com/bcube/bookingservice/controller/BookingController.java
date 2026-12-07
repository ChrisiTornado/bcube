package com.bcube.bookingservice.controller;

import com.bcube.bookingservice.security.ClientIpResolver;
import com.bcube.security.RequestingUser;
import com.bcube.bookingservice.service.BookingService;
import com.bcube.bookingservice.service.dto.request.BookStudioRequest;
import com.bcube.bookingservice.service.dto.request.AdminBookingQueryRequest;
import com.bcube.bookingservice.service.dto.request.UserBookingQueryRequest;
import com.bcube.bookingservice.service.dto.response.ApiResponse;
import com.bcube.bookingservice.config.BookingRules;
import com.bcube.bookingservice.service.dto.response.BookedSlotResponse;
import com.bcube.bookingservice.service.dto.response.BookingRulesResponse;
import com.bcube.bookingservice.service.dto.response.BookingDetailsResponse;
import com.bcube.bookingservice.service.dto.response.BookingResponse;
import com.bcube.bookingservice.service.impl.BookingServiceImpl;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;
import jakarta.servlet.http.HttpServletRequest;

import java.util.List;

@RestController
@RequiredArgsConstructor
@RequestMapping("/api/bookings")
public class BookingController {

    private final BookingService bookingService;
    private final ClientIpResolver clientIpResolver;
    private final BookingRules bookingRules;

    private String extractToken(String authorizationHeader) {
        return authorizationHeader.replace("Bearer ", "");
    }

    @GetMapping
    public ResponseEntity<ApiResponse<Page<BookingResponse>>> getBookings(
            @Valid AdminBookingQueryRequest request,
            @RequestHeader("Authorization") String authorizationHeader
    ) {
        Page<BookingResponse> bookings = bookingService.getBookings(
                request.getPage(),
                request.getSize(),
                request.getUserId(),
                request.getStudioId(),
                request.getSortBy(),
                request.getSortDirection(),
                extractToken(authorizationHeader)
        );
        return  ResponseEntity.ok(new ApiResponse<>("Freie Zeiten erfolgreich geladen", bookings));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<BookingDetailsResponse>> bookStudio(
            @Valid @RequestBody BookStudioRequest bookStudioRequest,
            @RequestHeader("Authorization") String authorizationHeader,
            HttpServletRequest httpRequest,
            @AuthenticationPrincipal Jwt jwt
    ) {
        String ipAddress = clientIpResolver.resolve(httpRequest);
        BookingDetailsResponse booking = bookingService.bookTimeSlot(bookStudioRequest, ipAddress, extractToken(authorizationHeader), RequestingUser.from(jwt));
        return ResponseEntity.ok(new ApiResponse<>(booking.getStudio().getName()+" erfolgreich gebucht", booking));
    }

    @GetMapping("/user/{userId}")
    public ResponseEntity<ApiResponse<Page<BookingResponse>>> getBookingsByUserId(@Valid UserBookingQueryRequest request, @RequestHeader("Authorization") String authorizationHeader, @AuthenticationPrincipal Jwt jwt) {
        String token = extractToken(authorizationHeader);
        Page<BookingResponse> bookings = bookingService.getBookingsByUserId(request.getUserId(), request.getPage(), request.getSize(), request.getStudioId(), request.getSortBy(), request.getSortDirection(), token, RequestingUser.from(jwt));
        return  ResponseEntity.ok(new ApiResponse<>("Buchungen erfolgreich geladen", bookings));
    }

    /**
     * Called by user-service before deleting an account - either the account owner deleting
     * their own account, or an admin deleting someone else's, both forwarding their own JWT.
     */
    @GetMapping("/user/{userId}/has-open")
    public ResponseEntity<ApiResponse<Boolean>> hasOpenBookings(@PathVariable Long userId, @AuthenticationPrincipal Jwt jwt) {
        boolean hasOpen = bookingService.hasOpenBookings(userId, RequestingUser.from(jwt));
        return ResponseEntity.ok(new ApiResponse<>("Offene Buchungen geprüft", hasOpen));
    }

    @GetMapping("/{bookingId}")
    public ResponseEntity<ApiResponse<BookingDetailsResponse>> getBookingById(
            @PathVariable Long bookingId,
            @RequestHeader("Authorization") String authorizationHeader,
            @AuthenticationPrincipal Jwt jwt
    ) {
        BookingDetailsResponse booking = bookingService.getBookingById(bookingId, extractToken(authorizationHeader), RequestingUser.from(jwt));
        return ResponseEntity.ok(new ApiResponse<>("Buchung erfolgreich gesendet", booking));
    }

    @DeleteMapping("/{bookingId}")
    public ResponseEntity<ApiResponse<BookingResponse>> stornoBookingById(
            @PathVariable Long bookingId,
            @RequestHeader("Authorization") String authorizationHeader,
            HttpServletRequest httpRequest,
            @AuthenticationPrincipal Jwt jwt
    ) {
        String ipAddress = clientIpResolver.resolve(httpRequest);
        BookingResponse booking = bookingService.stornoBooking(bookingId, ipAddress, extractToken(authorizationHeader), RequestingUser.from(jwt));
        String message = "Buchung: " + bookingId + " erfolgreich storniert"
                + (booking.getWarning() != null ? " " + booking.getWarning() : "");
        return ResponseEntity.ok(new ApiResponse<>(message, booking));
    }

    /** Public: the booking rules (slot grid, preselected range, horizon, storno refund), see BookingRules. */
    @GetMapping("/rules")
    public ResponseEntity<ApiResponse<BookingRulesResponse>> getRules() {
        return ResponseEntity.ok(new ApiResponse<>("Buchungsregeln erfolgreich geladen", BookingRulesResponse.of(bookingRules)));
    }

    /** Public (no auth) - lets guests see a studio's occupancy without exposing who booked it. */
    @GetMapping("/studio/{studioId}/slots")
    public ResponseEntity<ApiResponse<List<BookedSlotResponse>>> getBookedSlotsByStudio(@PathVariable Long studioId) {
        List<BookedSlotResponse> slots = bookingService.getBookedSlotsByStudioId(studioId);
        return ResponseEntity.ok(new ApiResponse<>("Belegte Zeiten erfolgreich geladen", slots));
    }

    /**
     * Called by studio-service right before it deletes a studio, forwarding the same admin JWT
     * that authorized the studio deletion itself (studio-service's delete endpoint is already
     * hasRole("ADMIN")-gated, so this route mirrors that here rather than introducing a separate
     * internal-key secret for an action that always does have a real admin token available).
     */
    @DeleteMapping("/studio/{studioId}")
    public ResponseEntity<ApiResponse<Void>> deleteBookingsByStudio(
            @PathVariable Long studioId,
            @RequestHeader("Authorization") String authorizationHeader
    ) {
        bookingService.deleteAllBookingsForStudio(studioId, extractToken(authorizationHeader));
        return ResponseEntity.ok(new ApiResponse<>("Buchungen erfolgreich gelöscht", null));
    }

    /**
     * Called by studio-service (admin JWT) when a cube gets another smartlock: its upcoming
     * bookings move to the new lock with new codes, the old ones are revoked.
     */
    @PatchMapping("/studio/{studioId}/smartlock")
    public ResponseEntity<ApiResponse<Void>> moveBookingsToSmartlock(
            @PathVariable Long studioId,
            @RequestBody java.util.Map<String, Long> body
    ) {
        Long smartlockId = body.get("smartlockId");
        if (smartlockId == null) {
            throw new IllegalArgumentException("Smartlock-ID ist erforderlich");
        }
        bookingService.moveStudioToSmartlock(studioId, smartlockId);
        return ResponseEntity.ok(new ApiResponse<>("Buchungen auf das neue Schloss übertragen", null));
    }
}
