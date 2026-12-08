package com.bcube.userservice.light;

import com.bcube.security.RequestingUser;
import com.bcube.userservice.service.dto.response.ApiResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** "Mein Cube": the signed-in user's light setting, the same in web and app. */
@RestController
@RequiredArgsConstructor
@RequestMapping("/api/users")
public class LightProfileController {

    private final LightProfileService lightProfiles;

    /** Public: guests can try the settings too (they're stored on their device only). */
    @GetMapping("/light-rules")
    public ResponseEntity<ApiResponse<LightRules>> rules() {
        return ResponseEntity.ok(new ApiResponse<>("Lichtregeln geladen", LightRules.CURRENT));
    }

    @GetMapping("/me/light-profile")
    public ResponseEntity<ApiResponse<LightProfileResponse>> get(@AuthenticationPrincipal Jwt jwt) {
        return ResponseEntity.ok(new ApiResponse<>("Lichtprofil geladen", lightProfiles.get(RequestingUser.from(jwt).userId())));
    }

    /** X-Client: "app" from the app; anything else counts as the web. */
    @PutMapping("/me/light-profile")
    public ResponseEntity<ApiResponse<LightProfileResponse>> save(@AuthenticationPrincipal Jwt jwt,
                                                                  @RequestHeader(value = "X-Client", required = false) String client,
                                                                  @Valid @RequestBody LightProfileValues values) {
        String source = "app".equalsIgnoreCase(client) ? "app" : "web";
        return ResponseEntity.ok(new ApiResponse<>("Lichtprofil gespeichert",
                lightProfiles.save(RequestingUser.from(jwt).userId(), values, source)));
    }
}
