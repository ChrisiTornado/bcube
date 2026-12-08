package com.bcube.userservice.service.impl;

import com.bcube.security.AuditLog;
import com.bcube.userservice.client.PaymentClient;
import com.bcube.userservice.config.LegalTerms;
import com.bcube.userservice.util.Emails;

import com.bcube.userservice.exception.EmailAlreadyTakenException;

import com.bcube.userservice.client.BookingClient;
import com.bcube.userservice.exception.UserHasOpenBookingsException;
import com.bcube.userservice.persistance.entity.Role;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.service.AdminService;
import com.bcube.userservice.service.dto.request.AdminUpdateUserRequest;
import com.bcube.userservice.service.dto.response.UserNameResponse;
import com.bcube.userservice.service.dto.response.UserResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

@Service
@RequiredArgsConstructor
public class AdminServiceImpl implements AdminService {
    private final UserRepository userRepository;
    private final com.bcube.userservice.security.AppleTokens appleTokens;
    private final BookingClient bookingClient;
    private final MailService mailService;
    private final LegalTerms legalTerms;
    private final AuditLog auditLog;
    private final PaymentClient paymentClient;

    @Override
    public Page<UserResponse> getAllUsers(int page, int size) {
        Pageable pageable = PageRequest.of(page, size);
        Page<User> userList = userRepository.findAll(pageable);
        return userList
                .map(user -> UserResponse.of(user, legalTerms.termsVersion()));
    }

    @Override
    public void deleteUser(long id, String token) {
        User user = userRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "User nicht gefunden"));

        if (bookingClient.hasOpenBookings(id, token)) {
            throw new UserHasOpenBookingsException(
                    "User hat noch offene Buchungen und kann nicht gelöscht werden. Bitte zuerst alle aktiven Buchungen stornieren."
            );
        }

        paymentClient.deleteCustomer(user.getId());
        // Signed in with Apple: its tokens go too (App Store rule); a failure is logged, never blocks.
        appleTokens.revoke(user.getAppleRefreshToken(), user.getAppleClientId());
        userRepository.delete(user);
        mailService.sendAccountDeletedEmail(user.getEmail(), user.getFirstName(), user.getLanguage());
        auditLog.record("USER_DELETED", "USER", id, "Konto " + user.getEmail() + " gelöscht");
    }

    @Override
    public UserResponse updateUser(long id, AdminUpdateUserRequest adminUpdateUserRequest) {
        User user = userRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "User nicht gefunden"));

        boolean wasAdmin = user.getRole() == Role.ADMIN;
        user.setFirstName(adminUpdateUserRequest.getFirstName());
        user.setLastName(adminUpdateUserRequest.getLastName());
        String email = Emails.normalize(adminUpdateUserRequest.getEmail());
        if (!user.getEmail().equalsIgnoreCase(email)
                && userRepository.existsByEmailIgnoreCaseAndIdNot(email, user.getId())) {
            throw new EmailAlreadyTakenException("Diese E-Mail-Adresse wird bereits verwendet");
        }
        user.setEmail(email);
        user.setPhone(adminUpdateUserRequest.getPhone());
        user.setRole(adminUpdateUserRequest.isAdmin() ? Role.ADMIN : Role.USER);

        boolean roleChanged = (user.getRole() == Role.ADMIN) != wasAdmin;
        User updated = userRepository.save(user);
        auditLog.record(roleChanged ? "USER_ROLE_CHANGED" : "USER_UPDATED", "USER", id,
                roleChanged
                        ? "Rolle von " + updated.getEmail() + " auf " + (updated.getRole() == Role.ADMIN ? "Admin" : "Kunde") + " gesetzt"
                        : "Konto " + updated.getEmail() + " bearbeitet");

        return UserResponse.of(updated, legalTerms.termsVersion());
    }

    @Override
    public Page<UserNameResponse> getUserNamesOfBookings(int page, int size) {
        Sort sort = Sort.by(
                Sort.Order.asc("lastName"),
                Sort.Order.asc("firstName")
        );
        Pageable pageable = PageRequest.of(page, size, sort);
        return userRepository.findUserNames(pageable);
    }
}
