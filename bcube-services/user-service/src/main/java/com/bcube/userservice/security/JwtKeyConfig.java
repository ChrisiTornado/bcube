package com.bcube.userservice.security;

import com.bcube.security.util.TextPatterns;
import com.bcube.security.BcubeJwt;
import com.nimbusds.jose.jwk.JWKSet;
import com.nimbusds.jose.jwk.RSAKey;
import com.nimbusds.jose.jwk.source.ImmutableJWKSet;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.util.StringUtils;

import java.security.GeneralSecurityException;
import java.security.KeyFactory;
import java.security.interfaces.RSAPrivateCrtKey;
import java.security.interfaces.RSAPublicKey;
import java.security.spec.PKCS8EncodedKeySpec;
import java.security.spec.RSAPublicKeySpec;
import java.util.Base64;

/**
 * The RSA key user-service signs tokens with (RS256). Only this service has the private key; the
 * others check tokens with the public key it publishes at /.well-known/jwks.json
 * ({@link JwksController}). This service checks its own tokens with the public key directly, so it
 * never calls itself over HTTP.
 * <p>
 * {@code JWT_PRIVATE_KEY}: a PKCS#8 RSA key (2048 bit or more), either as PEM or as the bare base64
 * of the DER bytes (one line, easier in .env files and Kubernetes secrets). Generate one with:
 * <pre>openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -outform DER | base64 | tr -d '\n'</pre>
 * {@code JWT_KEY_ID} names the key in the token header ({@code kid}); give a new key a new ID.
 */
@Configuration
public class JwtKeyConfig {

    private static final int MIN_KEY_BITS = 2048;

    @Bean
    RSAKey jwtSigningKey(@Value("${bcube.jwt.private-key:}") String privateKey,
                         @Value("${bcube.jwt.key-id}") String keyId) {
        if (!StringUtils.hasText(privateKey)) {
            throw new IllegalStateException("JWT_PRIVATE_KEY is not set - user-service needs an RSA key to sign tokens. "
                    + "Generate one: openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -outform DER | base64 | tr -d '\\n'");
        }
        RSAPrivateCrtKey priv = parsePrivateKey(privateKey);
        if (priv.getModulus().bitLength() < MIN_KEY_BITS) {
            throw new IllegalStateException("JWT_PRIVATE_KEY must be at least " + MIN_KEY_BITS + " bit");
        }
        return new RSAKey.Builder(publicKeyOf(priv)).privateKey(priv).keyID(keyId).build();
    }

    @Bean
    JwtEncoder jwtEncoder(RSAKey jwtSigningKey) {
        return new NimbusJwtEncoder(new ImmutableJWKSet<>(new JWKSet(jwtSigningKey)));
    }

    /** Replaces bcube-security's JWKS decoder in this service (it backs off when this bean exists). */
    @Bean
    JwtDecoder jwtDecoder(RSAKey jwtSigningKey) throws Exception {
        NimbusJwtDecoder decoder = NimbusJwtDecoder.withPublicKey(jwtSigningKey.toRSAPublicKey())
                .signatureAlgorithm(BcubeJwt.ALGORITHM)
                .build();
        decoder.setJwtValidator(BcubeJwt.validator());
        return decoder;
    }

    static RSAPrivateCrtKey parsePrivateKey(String value) {
        String base64 = value
                .replace("\\n", "")
                .replaceAll(TextPatterns.PEM_MARKERS, "")
                .replaceAll(TextPatterns.WHITESPACE, "");
        if (value.contains("BEGIN RSA PRIVATE KEY")) {
            throw new IllegalStateException("JWT_PRIVATE_KEY is in PKCS#1 format (BEGIN RSA PRIVATE KEY); "
                    + "use PKCS#8 - generate it with openssl genpkey, or convert with openssl pkcs8 -topk8 -nocrypt");
        }
        try {
            byte[] der = Base64.getDecoder().decode(base64);
            return (RSAPrivateCrtKey) KeyFactory.getInstance("RSA").generatePrivate(new PKCS8EncodedKeySpec(der));
        } catch (IllegalArgumentException | GeneralSecurityException | ClassCastException e) {
            throw new IllegalStateException("JWT_PRIVATE_KEY is not a valid PKCS#8 RSA private key", e);
        }
    }

    private static RSAPublicKey publicKeyOf(RSAPrivateCrtKey priv) {
        try {
            return (RSAPublicKey) KeyFactory.getInstance("RSA")
                    .generatePublic(new RSAPublicKeySpec(priv.getModulus(), priv.getPublicExponent()));
        } catch (GeneralSecurityException e) {
            throw new IllegalStateException(e);
        }
    }
}
