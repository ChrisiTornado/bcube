package com.bcube.userservice.service.dto.request;

import com.bcube.security.util.ValidationPatterns;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * Sent by payment-service, which only knows the paying user's id (not their email) - the
 * controller resolves the user itself via UserRepository. Shared by /payment-succeeded and
 * /payment-failed; amount is ignored (may be null) for the failed case.
 */
@Data
public class PaymentNotificationRequest {
    @NotNull
    private Long userId;

    @NotBlank
    private String studioName;

    @NotBlank
    private String date;

    private String amount;

    /** The invoice of a successful payment, attached to the receipt mail (null: no attachment). */
    @jakarta.validation.constraints.Size(max = 40)
    @jakarta.validation.constraints.Pattern(regexp = ValidationPatterns.INVOICE_NUMBER)
    private String invoiceNumber;

    /** The invoice PDF, base64; at most ~3 MB. */
    @jakarta.validation.constraints.Size(max = 4_000_000)
    private String invoicePdf;
}
