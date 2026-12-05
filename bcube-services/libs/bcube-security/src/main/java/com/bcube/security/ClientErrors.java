package com.bcube.security;

import org.springframework.beans.ConversionNotSupportedException;
import org.springframework.beans.TypeMismatchException;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.AuthenticationException;
import org.springframework.web.ErrorResponse;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;

import java.util.Optional;

/**
 * Recognizes the exceptions Spring throws when the <em>request</em> is wrong (unknown path, wrong
 * HTTP method, unreadable JSON, a path id that isn't a number, ...), so a service's catch-all
 * {@code @ExceptionHandler(Exception.class)} can answer with the right 4xx instead of 500:
 *
 * <pre>{@code
 * @ExceptionHandler(Exception.class)
 * ResponseEntity<ApiResponse<Void>> otherExceptions(Exception ex) {
 *     return ClientErrors.of(ex)
 *             .map(e -> ResponseEntity.status(e.status()).headers(e.headers())
 *                     .body(new ApiResponse<Void>(e.message(), null)))
 *             .orElseGet(() -> ...log and 500...);
 * }
 * }</pre>
 *
 * Without this, a catch-all handler swallows them before Spring can map them, e.g.
 * {@code GET /api/payments/admin} matched {@code /api/payments/{id}} and became a 500.
 */
public final class ClientErrors {

    /** What to answer: status, extra headers (e.g. {@code Allow} for 405) and a message for users. */
    public record ClientError(HttpStatusCode status, HttpHeaders headers, String message) {}

    private ClientErrors() {
    }

    /** The client error {@code ex} stands for, or empty if it's a real server-side failure. */
    public static Optional<ClientError> of(Exception ex) {
        // A path segment that can't even be converted (/api/payments/admin for /{id}) names a
        // resource that cannot exist: 404, the same as any other unknown URL.
        if (ex instanceof MethodArgumentTypeMismatchException mismatch
                && mismatch.getParameter().hasParameterAnnotation(PathVariable.class)) {
            return error(HttpStatus.NOT_FOUND, HttpHeaders.EMPTY);
        }
        // Query parameter / header of the wrong type. ConversionNotSupported is a server bug.
        if (ex instanceof TypeMismatchException && !(ex instanceof ConversionNotSupportedException)) {
            return error(HttpStatus.BAD_REQUEST, HttpHeaders.EMPTY);
        }
        if (ex instanceof HttpMessageNotReadableException) { // malformed or missing JSON body
            return error(HttpStatus.BAD_REQUEST, HttpHeaders.EMPTY);
        }
        // Thrown from inside a controller/service rather than by the security filter chain.
        if (ex instanceof AuthenticationException) {
            return error(HttpStatus.UNAUTHORIZED, HttpHeaders.EMPTY);
        }
        if (ex instanceof AccessDeniedException) {
            return error(HttpStatus.FORBIDDEN, HttpHeaders.EMPTY);
        }
        // Spring MVC's own exceptions carry their status: NoResourceFoundException (404),
        // HttpRequestMethodNotSupportedException (405 + Allow header), unsupported content
        // type (415), missing request parameter (400), ...
        if (ex instanceof ErrorResponse errorResponse && errorResponse.getStatusCode().is4xxClientError()) {
            return error(errorResponse.getStatusCode(), errorResponse.getHeaders());
        }
        return Optional.empty();
    }

    private static Optional<ClientError> error(HttpStatusCode status, HttpHeaders headers) {
        return Optional.of(new ClientError(status, headers, message(status)));
    }

    /** German, like the rest of the API's messages. */
    static String message(HttpStatusCode status) {
        return switch (status.value()) {
            case 400 -> "Ungültige Anfrage";
            case 401 -> "Bitte melde dich an";
            case 403 -> "Keine Berechtigung";
            case 404 -> "Nicht gefunden";
            case 405 -> "Diese Methode ist hier nicht erlaubt";
            case 406 -> "Dieses Antwortformat wird nicht unterstützt";
            case 413 -> "Die Anfrage ist zu groß";
            case 415 -> "Dieses Format wird nicht unterstützt";
            default -> "Ungültige Anfrage";
        };
    }
}
