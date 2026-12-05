package com.bcube.security;

import org.junit.jupiter.api.Test;
import org.springframework.core.MethodParameter;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.mock.http.MockHttpInputMessage;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class ClientErrorsTest {

    @SuppressWarnings("unused") // only its parameters are used, as MethodParameters
    void endpoint(@PathVariable Long id, @RequestParam Integer page) {
    }

    private static MethodArgumentTypeMismatchException mismatch(int parameterIndex) throws Exception {
        MethodParameter parameter = new MethodParameter(
                ClientErrorsTest.class.getDeclaredMethod("endpoint", Long.class, Integer.class), parameterIndex);
        return new MethodArgumentTypeMismatchException("admin", Long.class, "id", parameter, null);
    }

    @Test
    void pathIdThatIsNotANumberIsNotFound() throws Exception {
        // GET /api/payments/admin against /api/payments/{id}
        assertThat(ClientErrors.of(mismatch(0))).get()
                .satisfies(e -> {
                    assertThat(e.status()).isEqualTo(HttpStatus.NOT_FOUND);
                    assertThat(e.message()).isEqualTo("Nicht gefunden");
                });
    }

    @Test
    void queryParameterOfTheWrongTypeIsBadRequest() throws Exception {
        assertThat(ClientErrors.of(mismatch(1))).get()
                .extracting(ClientErrors.ClientError::status).isEqualTo(HttpStatus.BAD_REQUEST);
    }

    @Test
    void wrongMethodIs405WithAllowHeader() {
        var ex = new HttpRequestMethodNotSupportedException("GET", List.of("POST"));
        assertThat(ClientErrors.of(ex)).get().satisfies(e -> {
            assertThat(e.status()).isEqualTo(HttpStatus.METHOD_NOT_ALLOWED);
            assertThat(e.headers().getFirst(HttpHeaders.ALLOW)).isEqualTo("POST");
        });
    }

    @Test
    void unreadableBodyIsBadRequest() {
        var ex = new HttpMessageNotReadableException("bad json", new MockHttpInputMessage(new byte[0]));
        assertThat(ClientErrors.of(ex)).get()
                .extracting(ClientErrors.ClientError::status).isEqualTo(HttpStatus.BAD_REQUEST);
    }

    @Test
    void accessDeniedInsideTheAppIsForbidden() {
        assertThat(ClientErrors.of(new AccessDeniedException("no"))).get()
                .extracting(ClientErrors.ClientError::status).isEqualTo(HttpStatus.FORBIDDEN);
    }

    @Test
    void realFailuresStayServerErrors() {
        assertThat(ClientErrors.of(new IllegalStateException("db down"))).isEmpty();
        assertThat(ClientErrors.of(new NullPointerException())).isEmpty();
        assertThat(ClientErrors.of(new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE))).isEmpty();
    }
}
