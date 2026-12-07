package com.bcube.userservice.service;

import com.bcube.userservice.service.dto.request.UpdateOwnUserRequest;
import com.bcube.userservice.service.dto.response.UserResponse;

public interface UserService {
    UserResponse getUserById(long id);
    UserResponse updateOwnUser(long userId, UpdateOwnUserRequest updateOwnUserRequest, String token);
    void deleteOwnAccount(long userId, String token);
}