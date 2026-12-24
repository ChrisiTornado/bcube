package com.bcube.paymentservice.service;

import com.bcube.paymentservice.persistance.entity.Payment;
import com.bcube.paymentservice.persistance.entity.PaymentStatus;
import com.bcube.paymentservice.persistance.entity.StripeCustomer;
import com.bcube.paymentservice.persistance.repository.PaymentRepository;
import com.bcube.paymentservice.persistance.repository.StripeCustomerRepository;
import com.bcube.paymentservice.service.stripe.StripeService;
import com.bcube.security.RequestingUser;
import com.stripe.model.PaymentMethod;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

/**
 * Saved cards. Stripe keeps them under one customer per user; we keep only the customer id. A card
 * is saved only when the user ticks it (on Stripe's payment page, or in the app's PaymentSheet),
 * and can be removed in the settings.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class SavedCardService {

    private final StripeCustomerRepository customerRepository;
    private final PaymentRepository paymentRepository;
    private final StripeService stripeService;

    /** For paying with a saved card. Both null: pay without saved cards (card check, or already paid). */
    public record WalletSession(String customerId, String customerSessionClientSecret) {
        static final WalletSession NONE = new WalletSession(null, null);
    }

    public record SavedCard(String id, String brand, String last4, Long expMonth, Long expYear, String wallet) {
    }

    public WalletSession sessionFor(Long bookingId, boolean mobile, RequestingUser requester) {
        Payment payment = paymentRepository.findFirstByBookingIdOrderByIdDesc(bookingId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Zahlung nicht gefunden"));
        requester.requireSelfOrAdmin(payment.getUserId());
        // A card check (SetupIntent) never saves the card: it only proves the card once.
        if (payment.getStatus() != PaymentStatus.REQUIRES_PAYMENT || payment.getStripePaymentIntentId() == null
                || !requester.userId().equals(payment.getUserId())) {
            return WalletSession.NONE;
        }
        String customerId = customerOf(payment.getUserId(), true).orElseThrow();
        if (!stripeService.attachCustomer(payment.getStripePaymentIntentId(), customerId)) {
            return WalletSession.NONE;
        }
        // The web pays with the saved card directly; only the app's form needs a session.
        return new WalletSession(customerId, mobile ? stripeService.createCustomerSession(customerId) : null);
    }

    /** The user's Stripe customer, created on the first payment. */
    String customerFor(Long userId) {
        return customerOf(userId, true).orElseThrow();
    }

    public List<SavedCard> list(Long userId) {
        return customerOf(userId, false)
                .map(customerId -> stripeService.listCards(customerId).stream().map(SavedCardService::toCard).toList())
                .orElse(List.of());
    }

    public void remove(Long userId, String paymentMethodId) {
        String customerId = customerOf(userId, false)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Karte nicht gefunden"));
        if (!stripeService.detachCard(customerId, paymentMethodId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Karte nicht gefunden");
        }
    }

    /** With the account: the customer and every saved card go. */
    public void deleteCustomer(Long userId) {
        customerRepository.findById(userId).ifPresent(customer -> {
            stripeService.deleteCustomer(customer.getStripeCustomerId());
            customerRepository.delete(customer);
        });
    }

    private Optional<String> customerOf(Long userId, boolean create) {
        Optional<StripeCustomer> existing = customerRepository.findById(userId);
        if (existing.isPresent() || !create) {
            return existing.map(StripeCustomer::getStripeCustomerId);
        }
        // Idempotent at Stripe (key per user), so two parallel first payments get the same customer.
        String customerId = stripeService.createCustomer(userId);
        try {
            customerRepository.saveAndFlush(StripeCustomer.builder()
                    .userId(userId).stripeCustomerId(customerId).createdAt(Instant.now()).build());
        } catch (DataIntegrityViolationException e) {
            return customerRepository.findById(userId).map(StripeCustomer::getStripeCustomerId);
        }
        return Optional.of(customerId);
    }

    private static SavedCard toCard(PaymentMethod method) {
        PaymentMethod.Card card = method.getCard();
        String wallet = card.getWallet() == null ? null : card.getWallet().getType();
        return new SavedCard(method.getId(), card.getBrand(), card.getLast4(), card.getExpMonth(), card.getExpYear(), wallet);
    }
}
