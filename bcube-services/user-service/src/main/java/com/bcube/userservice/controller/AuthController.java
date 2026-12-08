package com.bcube.userservice.controller;

import com.bcube.security.RequestingUser;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import jakarta.servlet.http.HttpServletResponse;

import jakarta.servlet.http.HttpServletRequest;

import com.bcube.userservice.security.RefreshTokenCookie;

import com.bcube.userservice.service.dto.request.RefreshTokenRequest;

import com.bcube.userservice.service.AuthService;
import com.bcube.userservice.service.dto.request.*;
import com.bcube.userservice.service.dto.response.*;
import com.bcube.userservice.service.impl.AuthServiceImpl;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequiredArgsConstructor
@RequestMapping("/api/auth")
public class AuthController {
    private final AuthService authService;
    private final RefreshTokenCookie refreshTokenCookie;

    @PostMapping("/login")
    public ResponseEntity<ApiResponse<JwtResponse>> login(@Valid @RequestBody LoginRequest loginRequest,
                                                          HttpServletRequest request, HttpServletResponse servletResponse) {
        JwtResponse response = deliverRefreshToken(authService.login(loginRequest), request, servletResponse);
        return ResponseEntity.ok(new ApiResponse<>("Login erfolgreich, willkommen zurück " + response.getFirstName() + "!", response));
    }

    /** Creates the account; no session yet: the code from the mail comes first (/verify-email). */
    @PostMapping("/register")
    public ResponseEntity<ApiResponse<com.bcube.userservice.service.dto.response.VerificationPendingResponse>> register(
            @Valid @RequestBody RegisterRequest registerRequest) {
        return ResponseEntity.ok(new ApiResponse<>("Wir haben dir einen Code geschickt. Bitte bestätige deine E-Mail-Adresse.",
                authService.register(registerRequest)));
    }

    /** The sign-up code: confirms the address and signs in (the only way into a new e-mail account). */
    @PostMapping("/verify-email")
    public ResponseEntity<ApiResponse<JwtResponse>> verifyEmail(@Valid @RequestBody com.bcube.userservice.service.dto.request.VerifyEmailRequest body,
                                                                HttpServletRequest request, HttpServletResponse servletResponse) {
        JwtResponse response = deliverRefreshToken(authService.verifyEmail(body.email(), body.code()), request, servletResponse);
        return ResponseEntity.ok(new ApiResponse<>("E-Mail-Adresse bestätigt, willkommen " + response.getFirstName() + "!", response));
    }

    /** A new sign-up code; the same answer whether or not the address has an unconfirmed account. */
    @PostMapping("/verify-email/resend")
    public ResponseEntity<ApiResponse<Void>> resendEmailVerification(@Valid @RequestBody com.bcube.userservice.service.dto.request.EmailRequest body) {
        authService.resendEmailVerification(body.email());
        return ResponseEntity.ok(new ApiResponse<>("Code erfolgreich gesendet", null));
    }

    /** Sign in with Apple (web and iOS app): Apple's identity token in, our tokens out. */
    @PostMapping("/apple")
    public ResponseEntity<ApiResponse<JwtResponse>> apple(@Valid @RequestBody AppleSignInRequest appleRequest,
                                                          HttpServletRequest request, HttpServletResponse servletResponse) {
        JwtResponse response = deliverRefreshToken(authService.signInWithApple(appleRequest), request, servletResponse);
        return ResponseEntity.ok(new ApiResponse<>("Anmeldung mit Apple erfolgreich", response));
    }

    @PostMapping("/reset-password")
    public ResponseEntity<ApiResponse<ResetPasswordResponse>> resetPassword(@Valid @RequestBody ResetPasswordRequest resetPasswordRequest) {
        ResetPasswordResponse response = authService.resetPassword(resetPasswordRequest);
        return ResponseEntity.ok(new ApiResponse<>("Code erfolgreich gesendet",  response));
    }

    @PostMapping("/verify-code")
    public ResponseEntity<ApiResponse<VerifyCodeResponse>> verifyCode(@Valid @RequestBody VerifyCodeRequest verifyCodeRequest) {
        VerifyCodeResponse response = authService.verifyCode(verifyCodeRequest);
        return ResponseEntity.ok(new ApiResponse<>("Code bestätigt", response));
    }

    /** Public: the refresh token is the credential. */
    @PostMapping("/refresh")
    public ResponseEntity<ApiResponse<JwtResponse>> refresh(@RequestBody(required = false) RefreshTokenRequest body,
                                                            HttpServletRequest request, HttpServletResponse response) {
        JwtResponse renewed = authService.refresh(refreshTokenOf(body, request));
        return ResponseEntity.ok(new ApiResponse<>("Sitzung verlängert", deliverRefreshToken(renewed, request, response)));
    }

    /**
     * Signs out on every device: ends all sessions of the refresh token's owner. Access tokens
     * already issued run out within minutes.
     */
    @PostMapping("/logout")
    public ResponseEntity<ApiResponse<Void>> logout(@RequestBody(required = false) RefreshTokenRequest body,
                                                    HttpServletRequest request, HttpServletResponse response) {
        authService.logout(refreshTokenOf(body, request));
        if (refreshTokenCookie.requested(request)) {
            refreshTokenCookie.clear(request, response);
        }
        return ResponseEntity.ok(new ApiResponse<>("Abgemeldet", null));
    }

    /** From the body (app) or the HttpOnly cookie (web). */
    private String refreshTokenOf(RefreshTokenRequest body, HttpServletRequest request) {
        String fromBody = body != null ? body.getRefreshToken() : null;
        return fromBody != null && !fromBody.isBlank() ? fromBody : refreshTokenCookie.read(request);
    }

    /** The web gets its refresh token as HttpOnly cookie only, never in the body. */
    private JwtResponse deliverRefreshToken(JwtResponse response, HttpServletRequest request, HttpServletResponse servletResponse) {
        if (refreshTokenCookie.requested(request) && response.getRefreshToken() != null) {
            refreshTokenCookie.set(request, servletResponse, response.getRefreshToken());
            response.setRefreshToken(null);
        }
        return response;
    }

    @PostMapping("/change-password")
    public ResponseEntity<ApiResponse<ChangePasswordResponse>> changePassword(@Valid @RequestBody ChangePasswordRequest changePasswordRequest) {
        ChangePasswordResponse response = authService.changePassword(changePasswordRequest);
        return ResponseEntity.ok(new ApiResponse<>("Neues Passwort gespeichert", response));
    }
}