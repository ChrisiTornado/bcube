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

    @PostMapping("/register")
    public ResponseEntity<ApiResponse<JwtResponse>> register(@Valid @RequestBody RegisterRequest registerRequest,
                                                             HttpServletRequest request, HttpServletResponse servletResponse) {
        JwtResponse response = deliverRefreshToken(authService.register(registerRequest), request, servletResponse);
        return ResponseEntity.ok(new ApiResponse<>("Registrierung erfolgreich, willkommen " + response.getFirstName() + "!", response));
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

    /** Ends this session (its refresh token); the short-lived access token simply runs out. */
    @PostMapping("/logout")
    public ResponseEntity<ApiResponse<Void>> logout(@RequestBody(required = false) RefreshTokenRequest body,
                                                    HttpServletRequest request, HttpServletResponse response) {
        authService.logout(refreshTokenOf(body, request));
        if (refreshTokenCookie.requested(request)) {
            refreshTokenCookie.clear(request, response);
        }
        return ResponseEntity.ok(new ApiResponse<>("Abgemeldet", null));
    }

    /**
     * "Auf allen Geräten abmelden": ends every session of the signed-in user, this one too (the
     * apps then go to the login). Access tokens already issued stay valid for their last minutes.
     */
    @PostMapping("/logout-all")
    public ResponseEntity<ApiResponse<Void>> logoutEverywhere(@AuthenticationPrincipal Jwt jwt,
                                                              HttpServletRequest request, HttpServletResponse response) {
        authService.logoutEverywhere(RequestingUser.from(jwt).userId());
        if (refreshTokenCookie.requested(request)) {
            refreshTokenCookie.clear(request, response);
        }
        return ResponseEntity.ok(new ApiResponse<>("Auf allen Geräten abgemeldet", null));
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