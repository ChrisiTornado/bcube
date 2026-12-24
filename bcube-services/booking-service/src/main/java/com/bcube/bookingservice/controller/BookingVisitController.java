package com.bcube.bookingservice.controller;

import com.bcube.bookingservice.service.dto.response.PendingVisitResponse;
import com.bcube.bookingservice.client.StudioClient;
import com.bcube.bookingservice.persistance.entity.IncidentStatus;
import com.bcube.bookingservice.service.BookingService;
import com.bcube.bookingservice.service.BookingVisitService;
import com.bcube.bookingservice.service.IncidentService;
import com.bcube.bookingservice.service.dto.request.ConditionReportRequest;
import com.bcube.bookingservice.service.dto.request.UpdateIncidentRequest;
import com.bcube.bookingservice.service.dto.response.ApiResponse;
import com.bcube.bookingservice.service.dto.response.BookingDetailsResponse;
import com.bcube.bookingservice.service.dto.response.IncidentResponse;
import com.bcube.security.RequestingUser;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

/**
 * Check-in / check-out of a booking (its customer) and the incident reports made there (admins;
 * WebSecurityConfig restricts /api/bookings/incidents/** to ROLE_ADMIN).
 */
@RestController
@Validated
@RequiredArgsConstructor
@RequestMapping("/api/bookings")
public class BookingVisitController {
    private final BookingVisitService visitService;
    private final IncidentService incidentService;
    private final BookingService bookingService;
    private final StudioClient studioClient;

    /** Returns the booking as after the check-in, i.e. with the door code. */
    @PostMapping("/{bookingId}/check-in")
    public ResponseEntity<ApiResponse<BookingDetailsResponse>> checkIn(
            @PathVariable Long bookingId,
            @Valid @RequestBody ConditionReportRequest report,
            @RequestHeader("Authorization") String authorizationHeader,
            @AuthenticationPrincipal Jwt jwt
    ) {
        RequestingUser requester = RequestingUser.from(jwt);
        visitService.checkIn(bookingId, report, requester);
        BookingDetailsResponse booking = bookingService.getBookingById(bookingId, token(authorizationHeader), requester);
        return ResponseEntity.ok(new ApiResponse<>(message(report, "Eingecheckt", "Viel Spaß im Cube!"), booking));
    }

    @PostMapping("/{bookingId}/check-out")
    public ResponseEntity<ApiResponse<BookingDetailsResponse>> checkOut(
            @PathVariable Long bookingId,
            @Valid @RequestBody ConditionReportRequest report,
            @RequestHeader("Authorization") String authorizationHeader,
            @AuthenticationPrincipal Jwt jwt
    ) {
        RequestingUser requester = RequestingUser.from(jwt);
        visitService.checkOut(bookingId, report, requester);
        BookingDetailsResponse booking = bookingService.getBookingById(bookingId, token(authorizationHeader), requester);
        return ResponseEntity.ok(new ApiResponse<>(message(report, "Ausgecheckt", "Vielen Dank und bis zum nächsten Mal!"), booking));
    }

    /** The check-in or check-out the signed-in user has to do now; data is null when there is none. */
    @GetMapping("/visit/pending")
    public ResponseEntity<ApiResponse<PendingVisitResponse>> pendingVisit(@AuthenticationPrincipal Jwt jwt) {
        PendingVisitResponse pending = visitService.pending(RequestingUser.from(jwt).userId())
                .map(found -> new PendingVisitResponse(found.booking().getId(), found.step(),
                        studioName(found.booking().getStudioId()),
                        found.booking().getStartTime(), found.booking().getEndTime()))
                .orElse(null);
        return ResponseEntity.ok(new ApiResponse<>("Ein- und Auschecken geprüft", pending));
    }

    private String studioName(Long studioId) {
        try {
            return studioClient.getStudioById(studioId).getName();
        } catch (RuntimeException e) {
            return ""; // the dialog must come up even without the cube's name
        }
    }

    @GetMapping("/incidents")
    public ResponseEntity<ApiResponse<Page<IncidentResponse>>> incidents(
            @RequestParam(required = false) IncidentStatus status,
            @RequestParam(required = false) Long studioId,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ResponseEntity.ok(new ApiResponse<>("Meldungen erfolgreich geladen", incidentService.list(status, studioId, page, size)));
    }

    @GetMapping("/incidents/unresolved-count")
    public ResponseEntity<ApiResponse<Long>> unresolvedCount() {
        return ResponseEntity.ok(new ApiResponse<>("Offene Meldungen gezählt", incidentService.unresolvedCount()));
    }

    @GetMapping("/incidents/{id}")
    public ResponseEntity<ApiResponse<IncidentResponse>> incident(@PathVariable Long id) {
        return ResponseEntity.ok(new ApiResponse<>("Meldung erfolgreich geladen", incidentService.get(id)));
    }

    @PatchMapping("/incidents/{id}")
    public ResponseEntity<ApiResponse<IncidentResponse>> updateIncident(
            @PathVariable Long id,
            @Valid @RequestBody UpdateIncidentRequest request
    ) {
        return ResponseEntity.ok(new ApiResponse<>("Meldung gespeichert", incidentService.update(id, request)));
    }

    private static String token(String authorizationHeader) {
        return authorizationHeader.replace("Bearer ", "");
    }

    private static String message(ConditionReportRequest report, String action, String farewell) {
        return report.getCondition() == ConditionReportRequest.Condition.ISSUE
                ? action + ". Danke für deine Meldung, wir kümmern uns darum."
                : action + ". " + farewell;
    }
}
