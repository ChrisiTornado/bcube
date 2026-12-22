package com.bcube.userservice.security;

import com.bcube.security.i18n.Messages;
import com.bcube.userservice.i18n.RequestLanguage;
import com.bcube.userservice.config.LegalTerms;
import com.bcube.userservice.service.dto.response.UserResponse;
import com.bcube.userservice.service.impl.RefreshTokenService;

import com.bcube.userservice.util.Emails;

import com.bcube.userservice.persistance.entity.AuthProvider;
import com.bcube.userservice.persistance.entity.Role;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.service.impl.EmailVerificationService;
import com.bcube.userservice.service.impl.MailService;
import com.bcube.userservice.service.impl.UserDetailsImpl;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.core.user.OAuth2User;
import org.springframework.security.web.authentication.AuthenticationSuccessHandler;
import org.springframework.stereotype.Component;
import org.springframework.web.util.UriComponentsBuilder;

import java.io.IOException;
import java.util.List;
import java.util.UUID;

/**
 * Google's id-token never exposes a phone number and only sometimes exposes given/family name, so
 * the frontend needs to know whether the profile it just logged into is actually complete. Rather
 * than a JSON API response (this handler runs at the end of a browser redirect chain, not an XHR),
 * the outcome - including the JWT - is handed back via the URL fragment so it never lands in
 * server access logs or the Referer header. The mobile app gets the same fragment on its own URL
 * scheme (see {@link OAuth2ClientRedirects}).
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class OAuth2LoginSuccessHandler implements AuthenticationSuccessHandler {
    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtTokenProvider jwtTokenProvider;
    private final MailService mailService;
    private final OAuth2ClientRedirects redirects;
    private final RefreshTokenService refreshTokenService;
    private final RefreshTokenCookie refreshTokenCookie;
    private final LegalTerms legalTerms;
    private final EmailVerificationService emailVerification;

    @Override
    public void onAuthenticationSuccess(HttpServletRequest request, HttpServletResponse response, Authentication authentication) throws IOException, ServletException {
        OAuth2User oAuth2User = (OAuth2User) authentication.getPrincipal();

        String sub = oAuth2User.getName();
        String email = Emails.normalize(oAuth2User.getAttribute("email"));
        Boolean emailVerified = oAuth2User.getAttribute("email_verified");
        String givenName = oAuth2User.getAttribute("given_name");
        String familyName = oAuth2User.getAttribute("family_name");

        if (email == null || Boolean.FALSE.equals(emailVerified)) {
            response.sendRedirect(redirects.errorUrl(request, "oauth_email_unverified"));
            return;
        }

        User user = userRepository.findByEmailIgnoreCase(email).orElse(null);

        if (user == null) {
            user = User.builder()
                    .email(email)
                    .password(passwordEncoder.encode(UUID.randomUUID().toString()))
                    .firstName(givenName)
                    .lastName(familyName)
                    .phone(null)
                    .role(Role.USER)
                    .authProvider(AuthProvider.GOOGLE)
                    .providerId(sub)
                    // Unconfirmed until the code from the mail is entered (see below); the
                    // welcome mail follows with the confirmation.
                    .language(RequestLanguage.current().orElse(Messages.GERMAN))
                    .build();
            userRepository.save(user);
        } else if (user.getAuthProvider() == null || user.getAuthProvider() == AuthProvider.LOCAL) {
            // An email account meets its Google owner for the first time. Registration does not
            // prove the address, so whoever set the password may not be the owner: the password
            // and every open session end here (the owner can set a new password via reset).
            user.setAuthProvider(AuthProvider.GOOGLE);
            user.setProviderId(sub);
            user.setPassword(passwordEncoder.encode(UUID.randomUUID().toString()));
            user.setResetTokenHash(null);
            user.setResetVerifiedAt(null);
            if (!user.isEmailVerified()) {
                user.setEmailVerifiedAt(java.time.Instant.now()); // Google has confirmed the address
            }
            userRepository.save(user);
            refreshTokenService.revokeAll(user.getId());
        }

        // A new Google account (or one that never entered its code) gets no session yet: a code goes
        // to its address first, as with an e-mail sign-up. The client shows the code page.
        if (!user.isEmailVerified()) {
            try {
                emailVerification.sendSignUpCodeIfExpired(user);
            } catch (RuntimeException e) {
                log.warn("Bestätigungscode für Google-Konto konnte nicht gesendet werden: {}", e.getMessage());
                response.sendRedirect(redirects.errorUrl(request, "oauth"));
                return;
            }
            response.sendRedirect(UriComponentsBuilder.fromUriString(redirects.successUrl(request))
                    .fragment("verificationPending=true&email={email}")
                    .buildAndExpand(user.getEmail())
                    .encode()
                    .toUriString());
            return;
        }

        UserDetailsImpl userDetails = UserDetailsImpl.build(user);
        List<String> roles = userDetails.getAuthorities().stream().map(GrantedAuthority::getAuthority).toList();
        String jwt = jwtTokenProvider.generateToken(userDetails.getUsername(), userDetails.getId(), roles);

        boolean profileComplete = user.hasCompleteProfile();

        // The app gets the refresh token in the fragment; the web as HttpOnly cookie only.
        String refreshToken = refreshTokenService.issue(user.getId());
        if (!redirects.startedByApp(request)) {
            refreshTokenCookie.set(request, response, refreshToken);
            refreshToken = "";
        }

        String redirectUrl = UriComponentsBuilder.fromUriString(redirects.successUrl(request))
                .fragment("token={token}&refreshToken={refreshToken}&id={id}&email={email}&role={role}&firstName={firstName}&lastName={lastName}&phone={phone}&profileComplete={profileComplete}&authProvider={authProvider}&termsAccepted={termsAccepted}&emailVerified=true&language={language}")
                .buildAndExpand(
                        jwt,
                        refreshToken,
                        user.getId(),
                        user.getEmail(),
                        user.getRole().name(),
                        user.getFirstName() != null ? user.getFirstName() : "",
                        user.getLastName() != null ? user.getLastName() : "",
                        user.getPhone() != null ? user.getPhone() : "",
                        profileComplete,
                        user.getAuthProvider().name(),
                        // A Google sign-up accepts the terms in the app's completion step.
                        UserResponse.hasAccepted(user, legalTerms.termsVersion()),
                        user.getLanguage()
                )
                .encode()
                .toUriString();

        response.sendRedirect(redirectUrl);
    }

}
