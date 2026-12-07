package com.bcube.userservice.controller;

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

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<UserResponse>> getUserById(@PathVariable long id, @AuthenticationPrincipal Jwt jwt) {
        // By the user id in the token, not its email: the email can change, the id cannot.
        RequestingUser requester = RequestingUser.from(jwt);
        if (!requester.admin() && requester.userId() != id) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Kein Zugriff auf dieses Profil");
        }
        UserResponse user = userService.getUserById(id);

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
}
