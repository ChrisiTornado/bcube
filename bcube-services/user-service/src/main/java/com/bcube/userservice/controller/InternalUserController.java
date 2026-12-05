package com.bcube.userservice.controller;

import com.bcube.userservice.service.UserService;
import com.bcube.userservice.service.dto.response.ApiResponse;
import com.bcube.userservice.service.dto.response.UserResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * User lookup for other services when no user token is in scope - booking-service's reminder job
 * and the Stripe-webhook-driven booking confirmation need the user's email and first name. Under
 * /internal/**, so only callers with the shared X-Internal-Key get through (bcube-security), and
 * the Ingress never routes it. Same response shape as {@code GET /api/users/{id}}.
 */
@RestController
@RequiredArgsConstructor
@RequestMapping("/internal/users")
public class InternalUserController {
    private final UserService userService;

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<UserResponse>> getUserById(@PathVariable long id) {
        return ResponseEntity.ok(new ApiResponse<>("User erfolgreich geladen", userService.getUserById(id)));
    }
}
