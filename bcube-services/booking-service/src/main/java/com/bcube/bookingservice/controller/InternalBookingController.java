package com.bcube.bookingservice.controller;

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

    /** Called by payment-service's Stripe webhook handler, which has no user JWT to forward. */
    @PatchMapping("/{bookingId}/payment-status")
    public ResponseEntity<ApiResponse<Void>> updatePaymentStatus(
            @PathVariable Long bookingId,
            @RequestBody BookingPaymentStatusRequest request
    ) {
        bookingService.updatePaymentStatus(bookingId, request.getStatus());
        return ResponseEntity.ok(new ApiResponse<>("Zahlungsstatus aktualisiert", null));
    }
}
