package com.bcube.userservice.service;

import com.bcube.userservice.service.dto.request.*;
import com.bcube.userservice.service.dto.response.ChangePasswordResponse;
import com.bcube.userservice.service.dto.response.JwtResponse;
import com.bcube.userservice.service.dto.response.ResetPasswordResponse;
import com.bcube.userservice.service.dto.response.VerifyCodeResponse;

public interface AuthService {
    JwtResponse register(RegisterRequest registerRequest);
    JwtResponse login(LoginRequest loginRequest);
    ResetPasswordResponse resetPassword(ResetPasswordRequest resetPasswordRequest);
    VerifyCodeResponse verifyCode(VerifyCodeRequest verifyCodeRequest);
    ChangePasswordResponse changePassword(ChangePasswordRequest changePasswordRequest);
    /** A new access token (with the user's current data and role) and a new refresh token. */
    JwtResponse refresh(String refreshToken);
    void logout(String refreshToken);

    /** Ends every session of the user (all refresh tokens); access tokens run out within minutes. */
    void logoutEverywhere(Long userId);
}