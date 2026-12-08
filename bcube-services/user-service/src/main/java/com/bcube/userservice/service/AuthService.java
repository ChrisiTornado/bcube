package com.bcube.userservice.service;

import com.bcube.userservice.service.dto.request.*;
import com.bcube.userservice.service.dto.response.ChangePasswordResponse;
import com.bcube.userservice.service.dto.response.JwtResponse;
import com.bcube.userservice.service.dto.response.ResetPasswordResponse;
import com.bcube.userservice.service.dto.response.VerifyCodeResponse;

public interface AuthService {
    /** Creates the account and mails the code; no session until {@link #verifyEmail}. */
    com.bcube.userservice.service.dto.response.VerificationPendingResponse register(RegisterRequest registerRequest);
    /** The sign-up code: confirms the address and signs in. */
    JwtResponse verifyEmail(String email, String code);
    void resendEmailVerification(String email);
    JwtResponse login(LoginRequest loginRequest);

    JwtResponse signInWithApple(AppleSignInRequest request);
    ResetPasswordResponse resetPassword(ResetPasswordRequest resetPasswordRequest);
    VerifyCodeResponse verifyCode(VerifyCodeRequest verifyCodeRequest);
    ChangePasswordResponse changePassword(ChangePasswordRequest changePasswordRequest);
    /** A new access token (with the user's current data and role) and a new refresh token. */
    JwtResponse refresh(String refreshToken);
    void logout(String refreshToken);
}