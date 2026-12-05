package com.bcube.userservice.security;

import com.bcube.security.BcubeJwt;
import com.nimbusds.jose.jwk.RSAKey;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Component;

import java.time.Instant;
import java.util.List;

/** Issues the RS256 access tokens every service checks (contract: {@link BcubeJwt}). */
@Component
@RequiredArgsConstructor
public class JwtTokenProvider {

    private final JwtEncoder jwtEncoder;
    private final RSAKey jwtSigningKey;

    @Value("${jwt.expiration}")
    private long jwtExpiration;

    /**
     * userId is included so every downstream service can check "does this resource belong to
     * the caller" locally (Payment.userId, Booking.userId, etc. are all numeric, not email) -
     * without it, per-resource ownership checks are impossible without an extra round-trip to
     * user-service for every request.
     */
    public String generateToken(String email, Long userId, List<String> roles) {
        Instant now = Instant.now();
        JwtClaimsSet claims = JwtClaimsSet.builder()
                .issuer(BcubeJwt.ISSUER)
                .audience(List.of(BcubeJwt.AUDIENCE))
                .subject(email)
                .claim("userId", userId)
                .claim("roles", roles)
                .issuedAt(now)
                .expiresAt(now.plusMillis(jwtExpiration))
                .build();
        JwsHeader header = JwsHeader.with(BcubeJwt.ALGORITHM).keyId(jwtSigningKey.getKeyID()).build();
        return jwtEncoder.encode(JwtEncoderParameters.from(header, claims)).getTokenValue();
    }
}
