package com.bcube.studioservice.controller;

import com.bcube.studioservice.service.AdminStudioService;
import com.bcube.studioservice.service.StudioService;
import org.springframework.data.domain.Page;
import com.bcube.studioservice.service.dto.request.CreateStudioRequest;
import com.bcube.studioservice.service.dto.request.UpdateStudioRequest;
import com.bcube.studioservice.service.dto.response.ApiResponse;
import com.bcube.studioservice.service.dto.response.StudioResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequiredArgsConstructor
@RequestMapping("/api/admin/studios")
public class AdminStudioController {
    private final AdminStudioService adminStudioService;
    private final StudioService studioService;

    /** Every cube, inactive ones included (the public list shows active ones only). */
    @GetMapping("/page")
    public ResponseEntity<ApiResponse<Page<StudioResponse>>> getStudiosPage(@RequestParam(defaultValue = "0") int page, @RequestParam(defaultValue = "10") int size) {
        Page<StudioResponse> response = studioService.getStudiosPagination(page, size, true);
        return ResponseEntity.ok(new ApiResponse<>("Studios erfolgreich gesendet", response));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<StudioResponse>> createStudio(@Valid @RequestBody CreateStudioRequest createStudioRequest) {
        StudioResponse response = adminStudioService.createStudio(createStudioRequest);
        return ResponseEntity.ok(new ApiResponse<>("Studio erfolgreich erstellt", response));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<ApiResponse<Void>> deleteStudio(
            @PathVariable long id,
            @RequestHeader("Authorization") String authorizationHeader
    ) {
        adminStudioService.deleteStudio(id, authorizationHeader.replace("Bearer ", ""));
        return ResponseEntity.ok(new ApiResponse<>("Studio erfolgreich gelöscht", null));
    }

    @PutMapping("/{id}")
    public ResponseEntity<ApiResponse<StudioResponse>> updateStudio(
            @PathVariable long id,
            @Valid @RequestBody UpdateStudioRequest updateStudioRequest,
            @RequestHeader("Authorization") String authorizationHeader
    ) {
        StudioResponse response = adminStudioService.updateStudio(id, updateStudioRequest, authorizationHeader.replace("Bearer ", ""));
        return ResponseEntity.ok(new ApiResponse<>("Studio erfolgreich aktuallisiert", response));
    }
}