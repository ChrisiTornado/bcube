package com.bcube.userservice.service.dto.request;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class RefreshTokenRequest {
    /** The app sends it here; the web sends none (its token is in the HttpOnly cookie). */
    private String refreshToken;
}
