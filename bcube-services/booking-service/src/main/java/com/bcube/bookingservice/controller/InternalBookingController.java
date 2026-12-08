package com.bcube.bookingservice.controller;

import org.springframework.web.bind.annotation.GetMapping;
import java.util.List;
import com.bcube.bookingservice.service.BookingExportService;
import java.util.Map;

import com.bcube.bookingservice.service.BookingService;
import com.bcube.bookingservice.service.dto.request.BookingPaymentStatusRequest;
import com.bcube.bookingservice.service.dto.response.ApiResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Server-to-server endpoints of booking-service. Under /internal/**, so only callers with the
 * shared X-Internal-Key get through (bcube-security), and the Ingress never routes it.
 */
@RestController
@RequiredArgsConstructor
@RequestMapping("/internal/bookings")
public class InternalBookingController {

    private final BookingService bookingService;
    private final BookingExportService bookingExportService;

    /** user-service's data export: the user's bookings with check-in/out and incidents. */
    @GetMapping("/users/{userId}/export")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> exportFor(@PathVariable Long userId) {
        return ResponseEntity.ok(new ApiResponse<>("Buchungen für den Export", bookingExportService.exportFor(userId)));
    }

    /**
     * Called by payment-service's Stripe webhook handler, which has no user JWT to forward.
     * {@code confirmed: false} after a successful payment means payment-service must refund it.
     */
    @PatchMapping("/{bookingId}/payment-status")
    public ResponseEntity<ApiResponse<Map<String, Boolean>>> updatePaymentStatus(
            @PathVariable Long bookingId,
            @RequestBody BookingPaymentStatusRequest request
    ) {
        boolean confirmed = bookingService.updatePaymentStatus(bookingId, request.getStatus());
        return ResponseEntity.ok(new ApiResponse<>("Zahlungsstatus aktualisiert", Map.of("confirmed", confirmed)));
    }
}
