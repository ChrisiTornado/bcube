package com.bcube.paymentservice.service.stripe;

import java.util.List;
import com.stripe.exception.InvalidRequestException;
import com.stripe.param.PaymentIntentUpdateParams;
import com.stripe.param.CustomerListPaymentMethodsParams;
import com.stripe.param.CustomerSessionCreateParams;
import com.stripe.param.CustomerCreateParams;
import com.stripe.model.CustomerSession;
import com.stripe.model.Customer;
import com.bcube.paymentservice.exception.InvalidWebhookSignatureException;
import com.bcube.paymentservice.exception.StripeOperationException;
import com.stripe.exception.SignatureVerificationException;
import com.stripe.exception.StripeException;
import com.stripe.model.Event;
import com.stripe.model.PaymentIntent;
import com.stripe.model.PaymentMethod;
import com.stripe.model.Refund;
import com.stripe.model.SetupIntent;
import com.stripe.net.Webhook;
import com.stripe.param.PaymentIntentCreateParams;
import com.stripe.net.RequestOptions;
import com.stripe.param.RefundCreateParams;
import com.stripe.param.SetupIntentCreateParams;
import com.stripe.model.checkout.Session;
import com.stripe.param.CustomerUpdateParams;
import com.stripe.param.checkout.SessionCreateParams;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.util.Map;

@lombok.extern.slf4j.Slf4j
@Service
public class StripeService {

    @Value("${stripe.webhook.secret}")
    private String webhookSecret;

    public PaymentIntent createPaymentIntent(long amountCents, String currency, Map<String, String> metadata) {
        try {
            PaymentIntentCreateParams params = PaymentIntentCreateParams.builder()
                    .setAmount(amountCents)
                    .setCurrency(currency.toLowerCase())
                    .putAllMetadata(metadata)
                    // Only the card (Apple Pay and Google Pay are cards too): no Link, Klarna or
                    // other third-party method in the form, none that leaves the page.
                    .addPaymentMethodType("card")
                    .build();
            return PaymentIntent.create(params);
        } catch (StripeException e) {
            throw new StripeOperationException("Zahlung konnte nicht erstellt werden: " + e.getMessage(), e);
        }
    }

    public Refund createRefund(String paymentIntentId, long amountCents, String idempotencyKey) {
        try {
            RefundCreateParams params = RefundCreateParams.builder()
                    .setPaymentIntent(paymentIntentId)
                    .setAmount(amountCents)
                    .build();
            return Refund.create(params, RequestOptions.builder().setIdempotencyKey(idempotencyKey).build());
        } catch (StripeException e) {
            throw new StripeOperationException("Rückerstattung fehlgeschlagen: " + e.getMessage(), e);
        }
    }

    /**
     * Verifies a card without charging it - used for requiresCardVerification vouchers
     * (welcome voucher) redeeming to a FREE booking, so the card's fingerprint can still be
     * checked for prior abuse of the same voucher.
     */
    public SetupIntent createSetupIntent(Map<String, String> metadata) {
        try {
            SetupIntentCreateParams params = SetupIntentCreateParams.builder()
                    .putAllMetadata(metadata)
                    .addPaymentMethodType("card")
                    .build();
            return SetupIntent.create(params);
        } catch (StripeException e) {
            throw new StripeOperationException("Kartenprüfung konnte nicht erstellt werden: " + e.getMessage(), e);
        }
    }

    public String getSetupIntentCardFingerprint(String setupIntentId) {
        try {
            SetupIntent setupIntent = SetupIntent.retrieve(setupIntentId);
            // Only a completed check counts (not e.g. a card whose 3-D Secure failed).
            if (!"succeeded".equals(setupIntent.getStatus()) || setupIntent.getPaymentMethod() == null) {
                throw new IllegalArgumentException("Die Kartenprüfung ist nicht abgeschlossen");
            }
            PaymentMethod paymentMethod = PaymentMethod.retrieve(setupIntent.getPaymentMethod());
            return paymentMethod.getCard().getFingerprint();
        } catch (StripeException e) {
            throw new StripeOperationException("Kartenprüfung fehlgeschlagen: " + e.getMessage(), e);
        }
    }

    /**
     * How a PaymentIntent was paid, for the invoice: "Apple Pay (Visa •••• 4242)", "Visa •••• 4242",
     * or the method type for anything else. Null when Stripe cannot say (only cosmetic, never fails).
     */
    public String describePaymentMethod(String paymentIntentId) {
        try {
            PaymentIntent intent = PaymentIntent.retrieve(paymentIntentId);
            if (intent.getPaymentMethod() == null) {
                return null;
            }
            return paymentMethodLabel(PaymentMethod.retrieve(intent.getPaymentMethod()));
        } catch (StripeException | RuntimeException e) {
            log.warn("Zahlungsart für {} nicht abrufbar: {}", paymentIntentId, e.getMessage());
            return null;
        }
    }

    static String paymentMethodLabel(PaymentMethod method) {
        PaymentMethod.Card card = method.getCard();
        if (card == null) {
            return method.getType() == null ? null : method.getType().toUpperCase(java.util.Locale.ROOT);
        }
        String brand = switch (card.getBrand() == null ? "" : card.getBrand()) {
            case "visa" -> "Visa";
            case "mastercard" -> "Mastercard";
            case "amex" -> "American Express";
            case "maestro" -> "Maestro";
            case "" -> "Karte";
            default -> card.getBrand().substring(0, 1).toUpperCase(java.util.Locale.ROOT) + card.getBrand().substring(1);
        };
        String cardText = card.getLast4() == null ? brand : brand + " •••• " + card.getLast4();
        String walletType = card.getWallet() == null || card.getWallet().getType() == null ? "" : card.getWallet().getType();
        String wallet = switch (walletType) {
            case "apple_pay" -> "Apple Pay";
            case "google_pay" -> "Google Pay";
            default -> null;
        };
        return wallet == null ? cardText : wallet + " (" + cardText + ")";
    }

    /**
     * Cancels a PaymentIntent that has not been paid. Returns false when it can no longer be
     * cancelled because it succeeded or is processing - the webhook then decides.
     */
    public boolean cancelPaymentIntent(String paymentIntentId) {
        try {
            PaymentIntent intent = PaymentIntent.retrieve(paymentIntentId);
            switch (intent.getStatus()) {
                case "succeeded", "processing" -> { return false; }
                case "canceled" -> { return true; }
                default -> {
                    intent.cancel();
                    return true;
                }
            }
        } catch (StripeException e) {
            throw new StripeOperationException("Zahlung konnte nicht abgebrochen werden: " + e.getMessage(), e);
        }
    }

    /** Cancels a card check (SetupIntent) that has not been completed; errors are ignored. */
    public void cancelSetupIntent(String setupIntentId) {
        try {
            SetupIntent intent = SetupIntent.retrieve(setupIntentId);
            if (!"succeeded".equals(intent.getStatus()) && !"canceled".equals(intent.getStatus())) {
                intent.cancel();
            }
        } catch (StripeException ignored) {
            // Nothing is charged by a card check, so a leftover one costs nothing.
        }
    }

    /**
     * The PaymentIntent's status at Stripe ("succeeded", "processing", ...), or null when Stripe
     * can't be reached. Lets a payment be confirmed without waiting for the webhook.
     */
    public String paymentIntentStatus(String paymentIntentId) {
        try {
            return PaymentIntent.retrieve(paymentIntentId).getStatus();
        } catch (StripeException | RuntimeException e) {
            log.warn("Status von PaymentIntent {} nicht abrufbar: {}", paymentIntentId, e.getMessage());
            return null;
        }
    }

    public Event constructWebhookEvent(String payload, String sigHeader) {
        try {
            return Webhook.constructEvent(payload, sigHeader, webhookSecret);
        } catch (SignatureVerificationException e) {
            throw new InvalidWebhookSignatureException("Ungültige Webhook-Signatur");
        }
    }

    // ----- Stripe's hosted payment page (Checkout) -----

    /** {@code url} is null once the session is complete or expired. */
    public record CheckoutState(String id, String url, String status, String paymentStatus,
                                String paymentIntentId, String setupIntentId) {
    }

    /**
     * A card payment on Stripe's page: our page never shows a card field. The customer may save the
     * card there and sees saved ones again.
     */
    public CheckoutState createPaymentCheckout(long amountCents, String currency, String productName, String customerId,
                                               Map<String, String> metadata, String successUrl, String cancelUrl, String locale) {
        SessionCreateParams params = checkoutBase(SessionCreateParams.Mode.PAYMENT, metadata, successUrl, cancelUrl, locale)
                .setCustomer(customerId)
                .setSavedPaymentMethodOptions(SessionCreateParams.SavedPaymentMethodOptions.builder()
                        .setPaymentMethodSave(SessionCreateParams.SavedPaymentMethodOptions.PaymentMethodSave.ENABLED)
                        .build())
                .setPaymentIntentData(SessionCreateParams.PaymentIntentData.builder().putAllMetadata(metadata).build())
                .addLineItem(SessionCreateParams.LineItem.builder()
                        .setQuantity(1L)
                        .setPriceData(SessionCreateParams.LineItem.PriceData.builder()
                                .setCurrency(currency.toLowerCase())
                                .setUnitAmount(amountCents)
                                .setProductData(SessionCreateParams.LineItem.PriceData.ProductData.builder()
                                        .setName(productName).build())
                                .build())
                        .build())
                .build();
        return create(params);
    }

    /** The card check of a free booking on Stripe's page: nothing is charged or saved. */
    public CheckoutState createSetupCheckout(Map<String, String> metadata, String successUrl, String cancelUrl, String locale) {
        return create(checkoutBase(SessionCreateParams.Mode.SETUP, metadata, successUrl, cancelUrl, locale)
                .setSetupIntentData(SessionCreateParams.SetupIntentData.builder().putAllMetadata(metadata).build())
                .build());
    }

    private static SessionCreateParams.Builder checkoutBase(SessionCreateParams.Mode mode, Map<String, String> metadata,
                                                            String successUrl, String cancelUrl, String locale) {
        return SessionCreateParams.builder()
                .setMode(mode)
                .addPaymentMethodType(SessionCreateParams.PaymentMethodType.CARD)
                .setLocale("en".equals(locale) ? SessionCreateParams.Locale.EN : SessionCreateParams.Locale.DE)
                .putAllMetadata(metadata)
                .setSuccessUrl(successUrl)
                .setCancelUrl(cancelUrl);
    }

    private static CheckoutState create(SessionCreateParams params) {
        try {
            return state(Session.create(params));
        } catch (StripeException e) {
            throw new StripeOperationException("Die Bezahlseite konnte nicht geöffnet werden: " + e.getMessage(), e);
        }
    }

    public CheckoutState checkout(String sessionId) {
        try {
            return state(Session.retrieve(sessionId));
        } catch (StripeException e) {
            throw new StripeOperationException("Die Bezahlseite konnte nicht abgefragt werden: " + e.getMessage(), e);
        }
    }

    /** Closes the page for good; false when it was already paid (the payment then decides). */
    public boolean expireCheckout(String sessionId) {
        try {
            Session session = Session.retrieve(sessionId);
            if ("complete".equals(session.getStatus())) {
                return false;
            }
            if ("open".equals(session.getStatus())) {
                session.expire();
            }
            return true;
        } catch (StripeException e) {
            throw new StripeOperationException("Zahlung konnte nicht abgebrochen werden: " + e.getMessage(), e);
        }
    }

    private static CheckoutState state(Session session) {
        return new CheckoutState(session.getId(), session.getUrl(), session.getStatus(), session.getPaymentStatus(),
                session.getPaymentIntent(), session.getSetupIntent());
    }

    /** So Stripe's page does not ask for the e-mail again; only cosmetic, never fails. */
    public void setCustomerEmail(String customerId, String email) {
        try {
            Customer.retrieve(customerId).update(CustomerUpdateParams.builder().setEmail(email).build());
        } catch (StripeException e) {
            log.warn("E-Mail für Stripe-Kunden {} nicht gesetzt: {}", customerId, e.getMessage());
        }
    }

    // ----- Saved cards: one Stripe customer per user -----

    /** A customer carrying only our user id (no name or email: Stripe doesn't need them here). */
    public String createCustomer(Long userId) {
        try {
            Customer customer = Customer.create(CustomerCreateParams.builder()
                            .putMetadata("userId", String.valueOf(userId)).build(),
                    RequestOptions.builder().setIdempotencyKey("customer-" + userId).build());
            return customer.getId();
        } catch (StripeException e) {
            throw new StripeOperationException("Kundenkonto bei Stripe konnte nicht angelegt werden: " + e.getMessage(), e);
        }
    }

    /**
     * Puts the customer on a payment that doesn't have one yet, so the payment form can offer the
     * saved cards and saving the new one. False when Stripe no longer allows it (already paid).
     */
    public boolean attachCustomer(String paymentIntentId, String customerId) {
        try {
            PaymentIntent intent = PaymentIntent.retrieve(paymentIntentId);
            if (customerId.equals(intent.getCustomer())) {
                return true;
            }
            if (intent.getCustomer() != null) {
                return false;
            }
            intent.update(PaymentIntentUpdateParams.builder().setCustomer(customerId).build());
            return true;
        } catch (StripeException e) {
            return false;
        }
    }

    /**
     * Short-lived access for the app's PaymentSheet to the customer's saved cards: show them, save
     * the new card (the user ticks it), remove one.
     */
    public String createCustomerSession(String customerId) {
        try {
            var features = CustomerSessionCreateParams.Components.MobilePaymentElement.Features.builder()
                    .setPaymentMethodSave(CustomerSessionCreateParams.Components.MobilePaymentElement.Features.PaymentMethodSave.ENABLED)
                    .setPaymentMethodRemove(CustomerSessionCreateParams.Components.MobilePaymentElement.Features.PaymentMethodRemove.ENABLED)
                    .setPaymentMethodRedisplay(CustomerSessionCreateParams.Components.MobilePaymentElement.Features.PaymentMethodRedisplay.ENABLED)
                    .build();
            var components = CustomerSessionCreateParams.Components.builder()
                    .setMobilePaymentElement(CustomerSessionCreateParams.Components.MobilePaymentElement.builder()
                            .setEnabled(true).setFeatures(features).build())
                    .build();
            return CustomerSession.create(CustomerSessionCreateParams.builder()
                    .setCustomer(customerId).setComponents(components).build()).getClientSecret();
        } catch (StripeException e) {
            throw new StripeOperationException("Gespeicherte Karten konnten nicht geladen werden: " + e.getMessage(), e);
        }
    }

    public List<PaymentMethod> listCards(String customerId) {
        try {
            return Customer.retrieve(customerId).listPaymentMethods(
                    CustomerListPaymentMethodsParams.builder().setType(CustomerListPaymentMethodsParams.Type.CARD).setLimit(20L).build()
            ).getData();
        } catch (StripeException e) {
            throw new StripeOperationException("Gespeicherte Karten konnten nicht geladen werden: " + e.getMessage(), e);
        }
    }

    /** Removes the card if it belongs to [customerId]; false when it doesn't (or no longer exists). */
    public boolean detachCard(String customerId, String paymentMethodId) {
        try {
            PaymentMethod method = PaymentMethod.retrieve(paymentMethodId);
            if (!customerId.equals(method.getCustomer())) {
                return false;
            }
            method.detach();
            return true;
        } catch (InvalidRequestException e) {
            return false;
        } catch (StripeException e) {
            throw new StripeOperationException("Karte konnte nicht entfernt werden: " + e.getMessage(), e);
        }
    }

    /** Deletes the customer and with it every saved card. */
    public void deleteCustomer(String customerId) {
        try {
            Customer.retrieve(customerId).delete();
        } catch (InvalidRequestException e) {
            // Already gone.
        } catch (StripeException e) {
            throw new StripeOperationException("Kundenkonto bei Stripe konnte nicht gelöscht werden: " + e.getMessage(), e);
        }
    }
}
