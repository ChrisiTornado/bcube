package com.bcube.userservice.security;

import com.nimbusds.jose.jwk.JWKSet;
import com.nimbusds.jose.jwk.RSAKey;
import lombok.RequiredArgsConstructor;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.Duration;
import java.util.Map;

/**
 * Publishes the public half of the signing key, so the other services can check tokens without
 * holding any secret. Public by design (a public key is not a secret); the Ingress does not route
 * it, the services fetch it inside the cluster.
 */
@RestController
@RequiredArgsConstructor
public class JwksController {

    public static final String PATH = "/.well-known/jwks.json";

    private final RSAKey jwtSigningKey;

    @GetMapping(PATH)
    public ResponseEntity<Map<String, Object>> jwks() {
        return ResponseEntity.ok()
                .cacheControl(CacheControl.maxAge(Duration.ofMinutes(5)))
                .body(new JWKSet(jwtSigningKey.toPublicJWK()).toJSONObject());
    }
}
