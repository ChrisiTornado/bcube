package com.bcube.userservice.service.impl;

import com.bcube.userservice.util.Emails;

import com.bcube.userservice.exception.EmailAlreadyTakenException;

import com.bcube.userservice.client.PaymentClient;

import com.bcube.userservice.client.BookingClient;
import com.bcube.userservice.exception.UserHasOpenBookingsException;
import com.bcube.userservice.exception.UserNotFoundException;
import com.bcube.userservice.persistance.entity.AuthProvider;
import com.bcube.userservice.persistance.entity.Role;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.service.UserService;
import com.bcube.userservice.service.dto.request.UpdateOwnUserRequest;
import com.bcube.userservice.service.dto.response.UserResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

@Service
@RequiredArgsConstructor
public class UserServiceImpl implements UserService {
    private final UserRepository userRepository;
    private final BookingClient bookingClient;
    private final MailService mailService;
    private final PaymentClient paymentClient;

    @Override
    public UserResponse getUserById(long id) {
        User user = userRepository.findById(id)
                .orElseThrow(() -> new UserNotFoundException("User nicht gefunden: " + id));

        return new UserResponse(
                user.getId(),
                user.getRole() == Role.ADMIN,
                user.getEmail(),
                user.getPhone(),
                user.getFirstName(),
                user.getLastName(),
                user.getAuthProvider()
        );
    }

    @Override
    public UserResponse updateOwnUser(long userId, UpdateOwnUserRequest request, String token) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new UserNotFoundException("User nicht gefunden: " + userId));
        boolean hadPhone = StringUtils.hasText(user.getPhone());

        // Google-supplied fields (name, email) aren't user-editable once Google has actually
        // provided them - only ever accept a change here for whichever of them is still blank
        // (i.e. genuinely missing, being filled in for the first time via the complete-profile
        // flow). Phone always comes from the user directly, regardless of auth provider.
        if (user.getAuthProvider() == AuthProvider.GOOGLE) {
            if (!StringUtils.hasText(user.getFirstName())) {
                user.setFirstName(request.getFirstName());
            }
            if (!StringUtils.hasText(user.getLastName())) {
                user.setLastName(request.getLastName());
            }
        } else {
            user.setFirstName(request.getFirstName());
            user.setLastName(request.getLastName());
            String email = Emails.normalize(request.getEmail());
            if (!user.getEmail().equalsIgnoreCase(email)
                    && userRepository.existsByEmailIgnoreCaseAndIdNot(email, user.getId())) {
                throw new EmailAlreadyTakenException("Diese E-Mail-Adresse wird bereits verwendet");
            }
            user.setEmail(email);
        }
        user.setPhone(request.getPhone());
        userRepository.save(user);

        // Google accounts give their phone number only here (completing the profile): this is
        // their registration, so they get the welcome voucher now, like email sign-ups.
        if (user.getAuthProvider() == AuthProvider.GOOGLE && !hadPhone && StringUtils.hasText(user.getPhone())) {
            paymentClient.grantWelcomeVoucher(user.getId(), user.getPhone(), token);
        }
        return new UserResponse(
                user.getId(),
                user.getRole() == Role.ADMIN,
                user.getEmail(),
                user.getPhone(),
                user.getFirstName(),
                user.getLastName(),
                user.getAuthProvider()
        );
    }

    @Override
    public void deleteOwnAccount(long userId, String token) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new UserNotFoundException("User nicht gefunden: " + userId));

        if (bookingClient.hasOpenBookings(user.getId(), token)) {
            throw new UserHasOpenBookingsException(
                    "Dein Account kann nicht gelöscht werden, da noch nicht alle Buchungen abgeschlossen sind. Bitte storniere zuerst alle aktiven Buchungen."
            );
        }

        userRepository.delete(user);
        mailService.sendAccountDeletedEmail(user.getEmail(), user.getFirstName());
    }
}
