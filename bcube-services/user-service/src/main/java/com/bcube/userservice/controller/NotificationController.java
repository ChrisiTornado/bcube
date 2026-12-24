package com.bcube.userservice.controller;

import com.bcube.userservice.alerts.OpsAlertService;
import com.bcube.userservice.service.dto.request.OpsAlertRequest;

import com.bcube.userservice.service.dto.request.IncidentNotificationRequest;
import com.bcube.userservice.persistance.entity.Role;
import java.util.List;
import org.springframework.beans.factory.annotation.Value;
import com.bcube.userservice.exception.UserNotFoundException;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.service.dto.request.BookingNotificationRequest;
import com.bcube.userservice.service.dto.request.PaymentNotificationRequest;
import com.bcube.userservice.service.dto.request.RefundNotificationRequest;
import com.bcube.userservice.service.dto.response.ApiResponse;
import com.bcube.userservice.service.impl.MailService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/**
 * Called by other services (booking-service, payment-service) to trigger an email off the back of
 * something that happened there. Under /internal/**, so bcube-security only lets callers with the
 * shared X-Internal-Key through, and the Ingress never routes it. booking-service already has the
 * user's email in hand at its call sites and sends it directly, while payment-service only ever
 * knows the user's id, so those endpoints resolve the User via UserRepository here instead of
 * making payment-service look it up itself first.
 */
@RestController
@RequiredArgsConstructor
@RequestMapping("/internal/notifications")
public class NotificationController {
    private final MailService mailService;
    private final UserRepository userRepository;
    private final OpsAlertService opsAlertService;

    @Value("${bcube.incidents.notify-emails:}")
    private List<String> incidentNotifyEmails;

    private User resolveUser(Long userId) {
        return userRepository.findById(userId)
                .orElseThrow(() -> new UserNotFoundException("User nicht gefunden: " + userId));
    }

    @PostMapping("/booking-confirmed")
    public ResponseEntity<ApiResponse<Void>> bookingConfirmed(
            @Valid @RequestBody BookingNotificationRequest request
    ) {
        mailService.sendBookingConfirmedEmail(request.getEmail(), request.getFirstName(), request.getStudioName(), request.getDate(), request.getTime());
        return ResponseEntity.ok(new ApiResponse<>("Benachrichtigung gesendet", null));
    }

    @PostMapping("/booking-cancelled")
    public ResponseEntity<ApiResponse<Void>> bookingCancelled(
            @Valid @RequestBody BookingNotificationRequest request
    ) {
        mailService.sendBookingCancelledEmail(request.getEmail(), request.getFirstName(), request.getStudioName(), request.getDate(), request.getTime(), request.getRefundNote());
        return ResponseEntity.ok(new ApiResponse<>("Benachrichtigung gesendet", null));
    }

    @PostMapping("/booking-reminder")
    public ResponseEntity<ApiResponse<Void>> bookingReminder(
            @Valid @RequestBody BookingNotificationRequest request
    ) {
        mailService.sendBookingReminderEmail(request.getEmail(), request.getFirstName(), request.getStudioName(), request.getDate(), request.getTime());
        return ResponseEntity.ok(new ApiResponse<>("Benachrichtigung gesendet", null));
    }

    @PostMapping("/booking-code")
    public ResponseEntity<ApiResponse<Void>> bookingCode(
            @Valid @RequestBody BookingNotificationRequest request
    ) {
        mailService.sendBookingCodeEmail(request.getEmail(), request.getFirstName(), request.getStudioName(), request.getDate(), request.getTime(), request.getCode(), request.getCodeValidFrom());
        return ResponseEntity.ok(new ApiResponse<>("Benachrichtigung gesendet", null));
    }

    /**
     * To bcube.incidents.notify-emails (env INCIDENT_NOTIFY_EMAILS, comma-separated); when that is
     * empty, to every admin account.
     */
    @PostMapping("/incident-reported")
    public ResponseEntity<ApiResponse<Void>> incidentReported(
            @Valid @RequestBody IncidentNotificationRequest request
    ) {
        List<String> recipients = incidentNotifyEmails.stream().map(String::trim).filter(email -> !email.isEmpty()).toList();
        if (recipients.isEmpty()) {
            recipients = userRepository.findAllByRole(Role.ADMIN).stream().map(User::getEmail).toList();
        }
        mailService.sendIncidentReportedEmails(recipients, request);
        return ResponseEntity.ok(new ApiResponse<>("Benachrichtigung gesendet", null));
    }

    @PostMapping("/payment-succeeded")
    public ResponseEntity<ApiResponse<Void>> paymentSucceeded(
            @Valid @RequestBody PaymentNotificationRequest request
    ) {
        User user = resolveUser(request.getUserId());
        mailService.sendPaymentSucceededEmail(user.getEmail(), user.getFirstName(), request.getStudioName(), request.getDate(), request.getAmount(),
                invoiceAttachment(request));
        return ResponseEntity.ok(new ApiResponse<>("Benachrichtigung gesendet", null));
    }

    @PostMapping("/invoice")
    public ResponseEntity<ApiResponse<Void>> invoice(
            @Valid @RequestBody PaymentNotificationRequest request
    ) {
        User user = resolveUser(request.getUserId());
        mailService.sendInvoiceEmail(user.getEmail(), user.getFirstName(), request.getStudioName(), request.getDate(), request.getAmount(),
                invoiceAttachment(request));
        return ResponseEntity.ok(new ApiResponse<>("Benachrichtigung gesendet", null));
    }

    @PostMapping("/payment-failed")
    public ResponseEntity<ApiResponse<Void>> paymentFailed(
            @Valid @RequestBody PaymentNotificationRequest request
    ) {
        User user = resolveUser(request.getUserId());
        mailService.sendPaymentFailedEmail(user.getEmail(), user.getFirstName(), request.getStudioName(), request.getDate());
        return ResponseEntity.ok(new ApiResponse<>("Benachrichtigung gesendet", null));
    }

    @PostMapping("/refund-processed")
    public ResponseEntity<ApiResponse<Void>> refundProcessed(
            @Valid @RequestBody RefundNotificationRequest request
    ) {
        User user = resolveUser(request.getUserId());
        mailService.sendRefundProcessedEmail(user.getEmail(), user.getFirstName(), request.getStudioName(), request.getAmount());
        return ResponseEntity.ok(new ApiResponse<>("Benachrichtigung gesendet", null));
    }

    /** A problem that needs a person (no door code, failed refund, ...): mailed to the team, at most every 6 h. */
    @PostMapping("/ops-alert")
    public ResponseEntity<ApiResponse<Void>> opsAlert(@Valid @RequestBody OpsAlertRequest request) {
        opsAlertService.raise(request);
        return ResponseEntity.ok(new ApiResponse<>("Benachrichtigung gesendet", null));
    }

    /** The invoice PDF from payment-service, or null when none came along or it is not a PDF. */
    public static MailService.Attachment invoiceAttachment(PaymentNotificationRequest request) {
        if (request.getInvoicePdf() == null || request.getInvoicePdf().isBlank()) {
            return null;
        }
        byte[] pdf;
        try {
            pdf = java.util.Base64.getDecoder().decode(request.getInvoicePdf());
        } catch (IllegalArgumentException e) {
            return null;
        }
        if (pdf.length < 5 || !new String(pdf, 0, 5, java.nio.charset.StandardCharsets.US_ASCII).equals("%PDF-")) {
            return null;
        }
        String number = request.getInvoiceNumber() == null || request.getInvoiceNumber().isBlank() ? "bcube" : request.getInvoiceNumber();
        return new MailService.Attachment("Rechnung-" + number + ".pdf", pdf, "application/pdf");
    }
}
