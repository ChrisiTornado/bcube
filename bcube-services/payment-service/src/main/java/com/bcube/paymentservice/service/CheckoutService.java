package com.bcube.paymentservice.service;

import com.bcube.security.util.TextPatterns;
import com.bcube.paymentservice.client.UserClient;
import com.bcube.paymentservice.client.UserDto;
import com.bcube.paymentservice.persistance.entity.Payment;
import com.bcube.paymentservice.persistance.entity.PaymentStatus;
import com.bcube.paymentservice.persistance.repository.PaymentRepository;
import com.bcube.paymentservice.service.stripe.StripeService;
import com.bcube.security.RequestingUser;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.Map;

/**
 * Sends the customer to Stripe's hosted payment page. The booking's own PaymentIntent (or card
 * check) is stopped first, so the booking can never be paid twice.
 */
@Service
public class CheckoutService {

    private final PaymentRepository paymentRepository;
    private final StripeService stripeService;
    private final SavedCardService savedCardService;
    private final UserClient userClient;
    private final String frontendUrl;

    public CheckoutService(PaymentRepository paymentRepository, StripeService stripeService,
                           SavedCardService savedCardService, UserClient userClient,
                           @Value("${bcube.frontend-url}") String frontendUrl) {
        this.paymentRepository = paymentRepository;
        this.stripeService = stripeService;
        this.savedCardService = savedCardService;
        this.userClient = userClient;
        this.frontendUrl = frontendUrl.replaceAll(TextPatterns.TRAILING_SLASHES, "");
    }

    /** The URL of Stripe's page for this booking. */
    @Transactional
    public String start(Long bookingId, String locale, RequestingUser requester) {
        Payment payment = paymentRepository.findFirstForUpdateByBookingIdOrderByIdDesc(bookingId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Zahlung nicht gefunden"));
        // Only the customer: the card saved there is theirs.
        if (!requester.userId().equals(payment.getUserId())) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Nur die buchende Person kann bezahlen");
        }
        boolean cardCheck = payment.getStatus() == PaymentStatus.REQUIRES_CARD_VERIFICATION;
        if (!cardCheck && payment.getStatus() != PaymentStatus.REQUIRES_PAYMENT) {
            throw new IllegalStateException("Für diese Buchung ist keine Zahlung offen");
        }

        if (payment.getStripeCheckoutSessionId() != null) {
            StripeService.CheckoutState existing = stripeService.checkout(payment.getStripeCheckoutSessionId());
            if (existing.url() != null) {
                return existing.url();
            }
            if ("complete".equals(existing.status())) {
                throw new IllegalStateException("Diese Buchung wurde bereits bezahlt");
            }
        }

        // The return address comes from our configuration, never from the request.
        String back = frontendUrl + "/payment-return?booking=" + bookingId + "&result=";
        Map<String, String> metadata = Map.of(
                "bookingId", String.valueOf(bookingId),
                "userId", String.valueOf(payment.getUserId()));
        StripeService.CheckoutState session;
        if (cardCheck) {
            stripeService.cancelSetupIntent(payment.getStripeSetupIntentId());
            session = stripeService.createSetupCheckout(metadata, back + "success", back + "cancel", locale);
        } else {
            if (payment.getStripePaymentIntentId() != null) {
                if (!stripeService.cancelPaymentIntent(payment.getStripePaymentIntentId())) {
                    throw new IllegalStateException("Diese Buchung wurde bereits bezahlt");
                }
                payment.setStripePaymentIntentId(null);
            }
            String customerId = savedCardService.customerFor(payment.getUserId());
            UserDto user = userClient.findUser(payment.getUserId());
            if (user != null && user.getEmail() != null) {
                stripeService.setCustomerEmail(customerId, user.getEmail());
            }
            String product = payment.getStudioName() == null ? "bcube Buchung" : payment.getStudioName();
            session = stripeService.createPaymentCheckout(payment.getFinalAmountCents(), payment.getCurrency(), product,
                    customerId, metadata, back + "success", back + "cancel", locale);
        }
        payment.setStripeCheckoutSessionId(session.id());
        paymentRepository.save(payment);
        return session.url();
    }
}
