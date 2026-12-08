package com.bcube.userservice.service.impl;

import com.bcube.userservice.client.PaymentClient;
import com.bcube.userservice.config.LegalTerms;
import com.bcube.userservice.exception.EmailAlreadyTakenException;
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
 * Proving an e-mail address with a 6-digit code (valid 15 minutes).
 *
 * <ul>
 *   <li><b>Sign-up:</b> the account exists but cannot sign in until the code is entered
 *       ({@link #confirmSignUp}); only then are there tokens, the welcome mail and the voucher.</li>
 *   <li><b>New address in the profile:</b> the old one stays until the code sent to the new one
 *       is entered ({@link #confirmEmailChange}); the account stays signed in and verified.</li>
 * </ul>
 */
@Service
@RequiredArgsConstructor
public class EmailVerificationService {

    public static final Duration CODE_VALIDITY = Duration.ofMinutes(15);
    static final int MAX_ATTEMPTS = 5;
    private static final int MAX_RESENDS = 3;
    private static final int MAX_CONFIRMS = 10;

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final MailService mailService;
    private final PaymentClient paymentClient;
    private final RateLimiter rateLimiter;
    private final LegalTerms legalTerms;

    /** A new e-mail account: unconfirmed, and a code to its address. */
    public void startSignUp(User user) {
        user.setEmailVerifiedAt(null);
        user.setPendingEmail(null);
        sendCode(user, user.getEmail());
    }

    /** A changed address: kept aside until confirmed, the code goes to the new one. */
    public void startEmailChange(User user, String newEmail) {
        user.setPendingEmail(newEmail);
        sendCode(user, newEmail);
    }

    /** Signing in to an unconfirmed account with the right password: a fresh code unless one is still valid. */
    public void sendSignUpCodeIfExpired(User user) {
        if (user.getEmailCodeHash() == null || user.getEmailCodeExpiresAt() == null
                || Instant.now().isAfter(user.getEmailCodeExpiresAt()) || user.getEmailCodeAttempts() >= MAX_ATTEMPTS) {
            rateLimiter.check("verify-email-resend", user.getEmail(), MAX_RESENDS);
            startSignUp(user);
        }
    }

    private void sendCode(User user, String to) {
        String code = CodeGenerator.generateCode();
        user.setEmailCodeHash(passwordEncoder.encode(code));
        user.setEmailCodeExpiresAt(Instant.now().plus(CODE_VALIDITY));
        user.setEmailCodeAttempts(0);
        userRepository.save(user);
        mailService.sendEmailVerificationCode(to, user.getFirstName(), code);
    }

    /**
     * Public, before there is a session: a new code for an unconfirmed sign-up. Answers the same
     * whether or not the address has such an account (no probing which addresses are registered).
     */
    public void resendSignUp(String email) {
        rateLimiter.check("verify-email-resend", email, MAX_RESENDS);
        userRepository.findByEmailIgnoreCase(email)
                .filter(user -> !user.isEmailVerified())
                .ifPresent(this::startSignUp);
    }

    /**
     * Public: the code from the sign-up mail. Returns the now confirmed account, which the caller
     * signs in. Unknown address, confirmed account and wrong code all get the same answer.
     */
    public User confirmSignUp(String email, String code) {
        rateLimiter.check("verify-email-confirm", email, MAX_CONFIRMS);
        User user = userRepository.findByEmailIgnoreCase(email)
                .filter(candidate -> !candidate.isEmailVerified())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNPROCESSABLE_ENTITY, "Der eingegebene Code ist ungültig."));
        checkCode(user, code);
        user.setEmailVerifiedAt(Instant.now());
        clearCode(user);
        userRepository.save(user);
        rateLimiter.reset("verify-email-confirm", email);
        mailService.sendWelcomeEmail(user.getEmail(), user.getFirstName());
        return user;
    }

    /** After the first sign-in: the welcome voucher (needs the new session's token). */
    public void grantWelcomeVoucher(User user, String accessToken) {
        if (user.getAuthProvider() == AuthProvider.LOCAL && StringUtils.hasText(user.getPhone())) {
            paymentClient.grantWelcomeVoucher(user.getId(), user.getPhone(), accessToken);
        }
    }

    public void resendEmailChange(long userId) {
        User user = find(userId);
        if (user.getPendingEmail() == null) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Es wartet keine neue E-Mail-Adresse auf Bestätigung");
        }
        rateLimiter.check("verify-email-resend", user.getPendingEmail(), MAX_RESENDS);
        sendCode(user, user.getPendingEmail());
    }

    /** The code sent to the new address: from now on the account uses it. */
    public UserResponse confirmEmailChange(long userId, String code) {
        User user = find(userId);
        if (user.getPendingEmail() == null) {
            return UserResponse.of(user, legalTerms.termsVersion());
        }
        checkCode(user, code);
        if (userRepository.existsByEmailIgnoreCaseAndIdNot(user.getPendingEmail(), user.getId())) {
            user.setPendingEmail(null);
            clearCode(user);
            userRepository.save(user);
            throw new EmailAlreadyTakenException("Diese E-Mail-Adresse wird bereits verwendet");
        }
        user.setEmail(user.getPendingEmail());
        user.setPendingEmail(null);
        user.setEmailVerifiedAt(Instant.now());
        clearCode(user);
        userRepository.save(user);
        return UserResponse.of(user, legalTerms.termsVersion());
    }

    /** Leaves the address as it was. */
    public UserResponse cancelEmailChange(long userId) {
        User user = find(userId);
        user.setPendingEmail(null);
        clearCode(user);
        userRepository.save(user);
        return UserResponse.of(user, legalTerms.termsVersion());
    }

    private void checkCode(User user, String code) {
        if (user.getEmailCodeHash() == null || user.getEmailCodeAttempts() >= MAX_ATTEMPTS) {
            throw new ResponseStatusException(HttpStatus.UNPROCESSABLE_ENTITY, "Zu viele Fehlversuche. Bitte fordere einen neuen Code an.");
        }
        if (user.getEmailCodeExpiresAt() == null || Instant.now().isAfter(user.getEmailCodeExpiresAt())) {
            throw new ResponseStatusException(HttpStatus.GONE, "Der Code ist abgelaufen. Bitte fordere einen neuen an.");
        }
        if (code == null || !passwordEncoder.matches(code, user.getEmailCodeHash())) {
            user.setEmailCodeAttempts(user.getEmailCodeAttempts() + 1);
            userRepository.save(user);
            throw new ResponseStatusException(HttpStatus.UNPROCESSABLE_ENTITY, "Der eingegebene Code ist ungültig.");
        }
    }

    private static void clearCode(User user) {
        user.setEmailCodeHash(null);
        user.setEmailCodeExpiresAt(null);
        user.setEmailCodeAttempts(0);
    }

    private User find(long userId) {
        return userRepository.findById(userId)
                .orElseThrow(() -> new UserNotFoundException("User nicht gefunden: " + userId));
    }
}
