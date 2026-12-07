package com.bcube.paymentservice.service.dto.response;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.Instant;

/** A credit note for a refund; its PDF: GET /api/payments/{paymentId}/credit-notes/{id}. */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class CreditNoteResponse {
    private Long id;
    private String number;
    private Integer amountCents;
    private Instant issuedAt;
}
