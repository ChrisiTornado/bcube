package com.bcube.studioservice.controller;

import com.bcube.studioservice.service.StudioService;
import com.bcube.studioservice.service.dto.StudioAccessInfo;
import com.bcube.studioservice.service.dto.response.ApiResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Server-to-server only ({@code X-Internal-Key}, never routed by the ingress). */
@RestController
@RequiredArgsConstructor
@RequestMapping("/internal/studios")
public class InternalStudioController {

    private final StudioService studioService;

    /** booking-service: shown to a customer with their confirmed booking. */
    @GetMapping("/{id}/access-info")
    public ResponseEntity<ApiResponse<StudioAccessInfo>> getAccessInfo(@PathVariable long id) {
        return ResponseEntity.ok(new ApiResponse<>("Zugangsinfos geladen", studioService.getAccessInfo(id)));
    }
}
