package com.bcube.userservice.controller;

import com.bcube.userservice.service.dto.request.ConfirmEmailRequest;
import com.bcube.userservice.service.impl.EmailVerificationService;

import com.bcube.userservice.i18n.RequestLanguage;
import com.bcube.userservice.service.dto.request.AcceptTermsRequest;
import com.bcube.userservice.service.dto.request.PreferencesRequest;
import java.util.Map;
import com.bcube.security.RequestingUser;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import com.bcube.userservice.service.UserService;
import com.bcube.userservice.service.dto.request.UpdateOwnUserRequest;
import com.bcube.userservice.service.dto.response.ApiResponse;
import com.bcube.userservice.service.dto.response.UserResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequiredArgsConstructor
@RequestMapping("/api/users")
public class UserController {
    private final UserService userService;
    private final EmailVerificationService emailVerification;

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<UserResponse>> getUserById(@PathVariable long id, @AuthenticationPrincipal Jwt jwt) {
        // By the user id in the token, not its email: the email can change, the id cannot.
        RequestingUser requester = RequestingUser.from(jwt);
        if (!requester.admin() && requester.userId() != id) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Kein Zugriff auf dieses Profil");
        }
        UserResponse user = userService.getUserById(id);
        // The client loads its own profile at start: that keeps the email language in step with it.
        if (requester.userId() == id) {
            RequestLanguage.current().ifPresent(language -> userService.rememberLanguage(id, language));
        }

        return ResponseEntity.ok(new ApiResponse<>("User erfolgreich geladen", user));
    }

    @PutMapping("/me")
    public ResponseEntity<ApiResponse<UserResponse>> updateUser(
            @AuthenticationPrincipal Jwt jwt,
            @RequestHeader("Authorization") String authorizationHeader,
            @Valid @RequestBody UpdateOwnUserRequest updateOwnUserRequest
    ) {
        UserResponse user = userService.updateOwnUser(
                RequestingUser.from(jwt).userId(), updateOwnUserRequest, authorizationHeader.replace("Bearer ", ""));
        return ResponseEntity.ok(new ApiResponse<>("User erfolgreich aktualisiert", user));
    }

    @DeleteMapping("/me")
    public ResponseEntity<ApiResponse<Void>> deleteOwnAccount(
            @AuthenticationPrincipal Jwt jwt,
            @RequestHeader("Authorization") String authorizationHeader
    ) {
        userService.deleteOwnAccount(RequestingUser.from(jwt).userId(), authorizationHeader.replace("Bearer ", ""));
        return ResponseEntity.ok(new ApiResponse<>("Account erfolgreich gelöscht", null));
    }

    /** Accept the current terms and confirm the age (Google sign-ups, or after the terms changed). */
    @PostMapping("/me/terms")
    public ResponseEntity<ApiResponse<UserResponse>> acceptTerms(@AuthenticationPrincipal Jwt jwt,
                                                                 @Valid @RequestBody AcceptTermsRequest request) {
        return ResponseEntity.ok(new ApiResponse<>("Zustimmung gespeichert", userService.acceptTerms(RequestingUser.from(jwt).userId())));
    }


    /** Mails a new code to confirm the address (also after the address changed). */
    @PostMapping("/me/email-verification")
    public ResponseEntity<ApiResponse<Void>> resendEmailCode(@AuthenticationPrincipal Jwt jwt) {
        emailVerification.resend(RequestingUser.from(jwt).userId());
        return ResponseEntity.ok(new ApiResponse<>("Code erfolgreich gesendet", null));
    }

    @PostMapping("/me/email-verification/confirm")
    public ResponseEntity<ApiResponse<UserResponse>> confirmEmail(@AuthenticationPrincipal Jwt jwt,
                                                                 @RequestHeader("Authorization") String authorizationHeader,
                                                                 @Valid @RequestBody ConfirmEmailRequest request) {
        return ResponseEntity.ok(new ApiResponse<>("E-Mail-Adresse bestätigt", emailVerification.confirm(
                RequestingUser.from(jwt).userId(), request.code(), authorizationHeader.replace("Bearer ", ""))));
    }

    @PutMapping("/me/preferences")
    public ResponseEntity<ApiResponse<UserResponse>> updatePreferences(@AuthenticationPrincipal Jwt jwt,
                                                                       @Valid @RequestBody PreferencesRequest request) {
        return ResponseEntity.ok(new ApiResponse<>("Einstellungen gespeichert",
                userService.updatePreferences(RequestingUser.from(jwt).userId(), request.bookingReminders())));
    }

}
