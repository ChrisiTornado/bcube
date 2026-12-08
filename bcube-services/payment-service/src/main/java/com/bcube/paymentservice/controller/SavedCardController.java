package com.bcube.paymentservice.controller;

import com.bcube.paymentservice.service.SavedCardService;
import com.bcube.paymentservice.service.dto.response.ApiResponse;
import com.bcube.security.RequestingUser;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** The signed-in user's saved cards, and the session that shows them in the payment form. */
@RestController
@RequiredArgsConstructor
@RequestMapping("/api/payments")
public class SavedCardController {

    private final SavedCardService savedCardService;

    /** @param platform {@code app} for the app's PaymentSheet, anything else for the web */
    @PostMapping("/{bookingId}/wallet-session")
    public ResponseEntity<ApiResponse<SavedCardService.WalletSession>> walletSession(
            @PathVariable Long bookingId, @RequestParam(defaultValue = "web") String platform, @AuthenticationPrincipal Jwt jwt) {
        return ResponseEntity.ok(new ApiResponse<>("Zahlungsformular vorbereitet",
                savedCardService.sessionFor(bookingId, "app".equals(platform), RequestingUser.from(jwt))));
    }

    @GetMapping("/methods")
    public ResponseEntity<ApiResponse<List<SavedCardService.SavedCard>>> list(@AuthenticationPrincipal Jwt jwt) {
        return ResponseEntity.ok(new ApiResponse<>("Gespeicherte Karten geladen", savedCardService.list(RequestingUser.from(jwt).userId())));
    }

    @DeleteMapping("/methods/{paymentMethodId}")
    public ResponseEntity<ApiResponse<Void>> remove(@PathVariable String paymentMethodId, @AuthenticationPrincipal Jwt jwt) {
        savedCardService.remove(RequestingUser.from(jwt).userId(), paymentMethodId);
        return ResponseEntity.ok(new ApiResponse<>("Karte entfernt", null));
    }
}
