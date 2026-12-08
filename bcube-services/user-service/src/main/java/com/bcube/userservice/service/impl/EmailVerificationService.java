package com.bcube.userservice.service.impl;

import com.bcube.userservice.client.PaymentClient;
import com.bcube.userservice.config.LegalTerms;
import com.bcube.userservice.exception.UserNotFoundException;
import com.bcube.userservice.persistance.entity.AuthProvider;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.security.RateLimiter;
import com.bcube.userservice.service.dto.response.UserResponse;
import com.bcube.userservice.utility.CodeGenerator;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;
import org.springframework.web.server.ResponseStatusException;

import java.time.Duration;
import java.time.Instant;

/**
 * An e-mail sign-up gets a 6-digit code by mail and enters it in the web or the app. Until then
 * the account can sign in and look around, but booking-service refuses to book: so no booking
 * mails go to an address that isn't the user's. Confirming also starts what registration used to
 * start right away: the welcome mail and the welcome voucher.
 */
@Service
@RequiredArgsConstructor
public class EmailVerificationService {

    static final Duration CODE_VALIDITY = Duration.ofHours(24);
    static final int MAX_ATTEMPTS = 5;
    private static final int MAX_RESENDS = 3;

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final MailService mailService;
    private final PaymentClient paymentClient;
    private final RateLimiter rateLimiter;
    private final LegalTerms legalTerms;

    /** Marks the address unconfirmed and mails a fresh code (sign-up, changed address, resend). */
    public void start(User user) {
        String code = CodeGenerator.generateCode();
        user.setEmailVerifiedAt(null);
        user.setEmailCodeHash(passwordEncoder.encode(code));
        user.setEmailCodeExpiresAt(Instant.now().plus(CODE_VALIDITY));
        user.setEmailCodeAttempts(0);
        userRepository.save(user);
        mailService.sendEmailVerificationCode(user.getEmail(), user.getFirstName(), code);
    }

    public void resend(long userId) {
        User user = find(userId);
        if (user.isEmailVerified()) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Deine E-Mail-Adresse ist bereits bestätigt");
        }
        rateLimiter.check("verify-email-resend", user.getEmail(), MAX_RESENDS);
        start(user);
    }

    public UserResponse confirm(long userId, String code, String token) {
        User user = find(userId);
        if (user.isEmailVerified()) {
            return UserResponse.of(user, legalTerms.termsVersion());
        }
        if (user.getEmailCodeHash() == null || user.getEmailCodeAttempts() >= MAX_ATTEMPTS) {
            throw new ResponseStatusException(HttpStatus.UNPROCESSABLE_ENTITY, "Zu viele Fehlversuche. Bitte fordere einen neuen Code an.");
        }
        if (user.getEmailCodeExpiresAt() == null || Instant.now().isAfter(user.getEmailCodeExpiresAt())) {
            throw new ResponseStatusException(HttpStatus.GONE, "Der Code ist abgelaufen. Bitte fordere einen neuen an.");
        }
        if (!passwordEncoder.matches(code, user.getEmailCodeHash())) {
            user.setEmailCodeAttempts(user.getEmailCodeAttempts() + 1);
            userRepository.save(user);
            throw new ResponseStatusException(HttpStatus.UNPROCESSABLE_ENTITY, "Der eingegebene Code ist ungültig.");
        }

        user.setEmailVerifiedAt(Instant.now());
        user.setEmailCodeHash(null);
        user.setEmailCodeExpiresAt(null);
        user.setEmailCodeAttempts(0);
        userRepository.save(user);

        mailService.sendWelcomeEmail(user.getEmail(), user.getFirstName());
        if (user.getAuthProvider() == AuthProvider.LOCAL && StringUtils.hasText(user.getPhone())) {
            paymentClient.grantWelcomeVoucher(user.getId(), user.getPhone(), token);
        }
        return UserResponse.of(user, legalTerms.termsVersion());
    }

    private User find(long userId) {
        return userRepository.findById(userId)
                .orElseThrow(() -> new UserNotFoundException("User nicht gefunden: " + userId));
    }
}
