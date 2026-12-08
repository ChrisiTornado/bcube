package com.bcube.userservice.security;

import com.nimbusds.jose.crypto.ECDSAVerifier;
import com.nimbusds.jose.jwk.Curve;
import com.nimbusds.jose.jwk.ECKey;
import com.nimbusds.jose.jwk.gen.ECKeyGenerator;
import com.nimbusds.jwt.SignedJWT;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.RestClient;

import java.time.Instant;
import java.util.Base64;

import static org.assertj.core.api.Assertions.assertThat;

class AppleTokensTest {

    private static final ECKey KEY = generate();

    private static ECKey generate() {
        try {
            return new ECKeyGenerator(Curve.P_256).generate();
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    /** As in the .p8 file, with line breaks written as \n the way an env var holds it. */
    private static String p8() throws Exception {
        String base64 = Base64.getMimeEncoder(64, "\n".getBytes()).encodeToString(KEY.toECPrivateKey().getEncoded());
        return ("-----BEGIN PRIVATE KEY-----\n" + base64 + "\n-----END PRIVATE KEY-----").replace("\n", "\\n");
    }

    private static AppleTokens tokens(String team, String keyId, String pem) {
        return new AppleTokens(team, keyId, pem, "https://bcube.at", RestClient.builder());
    }

    @Test
    void theClientSecretIsSignedForAppleWithTheKey() throws Exception {
        AppleTokens tokens = tokens("TEAM123", "KEY456", p8());
        assertThat(tokens.enabled()).isTrue();

        SignedJWT secret = SignedJWT.parse(tokens.clientSecret("at.bcube.app", Instant.now()));

        assertThat(secret.verify(new ECDSAVerifier(KEY.toPublicJWK()))).isTrue();
        assertThat(secret.getHeader().getKeyID()).isEqualTo("KEY456");
        assertThat(secret.getJWTClaimsSet().getIssuer()).isEqualTo("TEAM123");
        assertThat(secret.getJWTClaimsSet().getSubject()).isEqualTo("at.bcube.app");
        assertThat(secret.getJWTClaimsSet().getAudience()).containsExactly("https://appleid.apple.com");
    }

    @Test
    void theStoredTokenIsEncrypted() throws Exception {
        AppleTokens tokens = tokens("TEAM123", "KEY456", p8());

        String sealed = tokens.seal("r.refresh-token");

        assertThat(sealed).doesNotContain("refresh");
        assertThat(tokens.seal("r.refresh-token")).as("a new IV each time").isNotEqualTo(sealed);
        assertThat(tokens.open(sealed)).isEqualTo("r.refresh-token");
    }

    @Test
    void withoutTheKeyNothingIsExchangedAndRevokingReportsIt() {
        AppleTokens off = tokens("", "", "");

        assertThat(off.enabled()).isFalse();
        assertThat(off.exchange("code", "at.bcube.app", false)).isEmpty();
        assertThat(off.revoke("sealed", "at.bcube.app")).isFalse();
        assertThat(off.revoke(null, null)).as("never signed in with a code: nothing to revoke").isTrue();
    }
}
