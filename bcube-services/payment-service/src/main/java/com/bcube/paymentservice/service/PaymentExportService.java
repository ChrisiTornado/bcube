package com.bcube.paymentservice.service;

import com.bcube.paymentservice.persistance.entity.Payment;
import com.bcube.paymentservice.persistance.repository.PaymentRefundRepository;
import com.bcube.paymentservice.persistance.repository.PaymentRepository;
import com.bcube.paymentservice.persistance.repository.VoucherRedemptionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** A user's payments, refunds and voucher uses for the data export (user-service). */
@Service
@RequiredArgsConstructor
public class PaymentExportService {

    private final PaymentRepository paymentRepository;
    private final PaymentRefundRepository refundRepository;
    private final VoucherRedemptionRepository redemptionRepository;
    private final SavedCardService savedCardService;

    @Transactional(readOnly = true)
    public Map<String, Object> exportFor(Long userId) {
        List<Map<String, Object>> payments = paymentRepository.findAllByUserIdOrderByCreatedAtAsc(userId).stream()
                .map(this::payment).toList();
        List<Map<String, Object>> vouchers = redemptionRepository.findAllByUserIdOrderByIdAsc(userId).stream().map(r -> {
            Map<String, Object> row = new LinkedHashMap<>();
            row.put("voucherId", r.getVoucherId());
            row.put("status", r.getStatus());
            row.put("grantedAt", r.getGrantedAt());
            row.put("redeemedAt", r.getRedeemedAt());
            row.put("bookingId", r.getBookingId());
            return row;
        }).toList();
        Map<String, Object> export = new LinkedHashMap<>();
        export.put("payments", payments);
        export.put("vouchers", vouchers);
        // Only what identifies the card for the user; the card itself is stored at Stripe.
        List<Map<String, Object>> cards;
        try {
            cards = savedCardService.list(userId).stream().map(c -> {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("brand", c.brand());
                row.put("last4", c.last4());
                row.put("expires", c.expMonth() + "/" + c.expYear());
                return row;
            }).toList();
        } catch (RuntimeException e) {
            cards = List.of();
        }
        export.put("savedCards", cards);
        return export;
    }

    private Map<String, Object> payment(Payment p) {
        Map<String, Object> row = new LinkedHashMap<>();
        row.put("id", p.getId());
        row.put("bookingId", p.getBookingId());
        row.put("cube", p.getStudioName());
        row.put("bookingDate", p.getBookingDate());
        row.put("amountCents", p.getFinalAmountCents());
        row.put("discountCents", p.getDiscountAmountCents());
        row.put("refundedCents", p.getRefundedAmountCents());
        row.put("currency", p.getCurrency());
        row.put("status", p.getStatus());
        row.put("invoiceNumber", p.getInvoiceNumber());
        row.put("invoiceIssuedAt", p.getInvoiceIssuedAt());
        row.put("createdAt", p.getCreatedAt());
        row.put("creditNotes", refundRepository.findAllByPaymentIdOrderByIdAsc(p.getId()).stream().map(r -> {
            Map<String, Object> note = new LinkedHashMap<>();
            note.put("number", r.getCreditNoteNumber());
            note.put("amountCents", r.getAmountCents());
            note.put("issuedAt", r.getIssuedAt());
            return note;
        }).toList());
        return row;
    }
}
