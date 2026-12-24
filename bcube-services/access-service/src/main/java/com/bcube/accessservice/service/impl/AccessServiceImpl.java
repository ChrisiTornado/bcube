package com.bcube.accessservice.service.impl;

import com.bcube.accessservice.exception.AccessCodeDoesNotExistException;
import com.bcube.accessservice.exception.BookingDoneException;
import com.bcube.accessservice.exception.EncryptionException;
import com.bcube.accessservice.persistance.entity.AccessPermission;
import com.bcube.accessservice.persistance.repository.AccessRepository;
import com.bcube.accessservice.service.AccessService;
import com.bcube.accessservice.service.dto.request.AccessRequest;
import com.bcube.accessservice.service.dto.response.AccessCodeResponse;
import com.bcube.accessservice.service.dto.response.StornoResponse;
import com.bcube.accessservice.service.nuki.NukiService;
import com.bcube.accessservice.utility.CryptoUtil;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Instant;
import java.util.List;

@Service
@RequiredArgsConstructor
public class AccessServiceImpl implements AccessService {
    private static final SecureRandom secureRandom = new SecureRandom();
    private final NukiService nukiService;
    private final AccessRepository accessRepository;
    private final CryptoUtil cryptoUtil;
    private final NukiCleanupService nukiCleanupService;

    @Override
    @Transactional
    public AccessCodeResponse createPermission(AccessRequest accessRequest) {
        Instant validFrom = Instant.parse(accessRequest.getValidFrom());
        Instant validUntil = Instant.parse(accessRequest.getValidUntil());

        Instant now = Instant.now();

        if (now.isAfter(validFrom)) {
            throw new BookingDoneException("Booking done");
        }

        if (validFrom.isAfter(validUntil)) {
            throw new IllegalArgumentException("Invalid time range");
        }

        int pinCode = generateAccessCode();
        String encryptedPin;
        try {
            encryptedPin = cryptoUtil.encrypt(Integer.toString(pinCode));
        } catch (Exception e) {
            throw new EncryptionException("PIN encryption failed");
        }

        // A new code for a booking (a retry, or a cube that moved to another lock) replaces the old
        // one. The new code goes into the lock first: if that fails, everything rolls back and the
        // old code still works (deleting it in Nuki first could not be rolled back).
        List<AccessPermission> previous = accessRepository.findAllByBookingIdAndRevokeRequestedAtIsNull(accessRequest.getBookingId());

        AccessPermission accessPermission = new AccessPermission();
        accessPermission.setBookingId(accessRequest.getBookingId());
        accessPermission.setSmartLockId(accessRequest.smartlockId);
        accessPermission.setAccessCode(encryptedPin);
        accessPermission.setValidFrom(validFrom);
        accessPermission.setValidUntil(validUntil);

        // Saved first: the code's name in Nuki carries the row id. If Nuki fails, all of it rolls back.
        accessPermission = accessRepository.save(accessPermission);
        nukiService.addSmartKeyCode(accessRequest.getBookingId(), accessPermission.getId(), pinCode, accessRequest.smartlockId, validFrom, validUntil);
        revoke(previous);
        return new AccessCodeResponse(pinCode, validFrom, validUntil);
    }

    /**
     * Revokes the booking's code: it is no longer shown, and removed from the lock right away if
     * Nuki answers - otherwise {@link NukiCleanupService} retries. Never fails because of Nuki, so
     * a storno is never blocked by it.
     */
    @Override
    @Transactional
    public StornoResponse deletePermission(Long bookingId) {
        if (accessRepository.findAllByBookingIdOrderByIdDesc(bookingId).isEmpty()) {
            throw new AccessCodeDoesNotExistException("Access code does not exist");
        }
        revokeAll(bookingId);
        return new StornoResponse(true);
    }

    private void revokeAll(Long bookingId) {
        revoke(accessRepository.findAllByBookingIdAndRevokeRequestedAtIsNull(bookingId));
    }

    private void revoke(List<AccessPermission> permissions) {
        Instant now = Instant.now();
        for (AccessPermission permission : permissions) {
            permission.setRevokeRequestedAt(now);
            nukiCleanupService.removeFromLock(permission);
            accessRepository.save(permission);
        }
    }

    @Override
    public AccessCodeResponse getAccessCode(Long bookingId) {
        AccessPermission permission = accessRepository.findFirstByBookingIdAndRevokeRequestedAtIsNullOrderByIdDesc(bookingId)
                .orElseThrow(() -> new AccessCodeDoesNotExistException("Access code does not exist"));

        String decryptedPin;
        try {
            decryptedPin = cryptoUtil.decrypt(permission.getAccessCode());
        } catch (Exception e) {
            throw new EncryptionException("Zutrittscode konnte nicht gelesen werden");
        }
        return new AccessCodeResponse(Integer.parseInt(decryptedPin), permission.getValidFrom(), permission.getValidUntil());
    }

    @Override
    public Instant getFirstEntry(Long bookingId) {
        return accessRepository.findFirstByBookingIdAndRevokeRequestedAtIsNullOrderByIdDesc(bookingId)
                .flatMap(permission -> nukiService.firstKeypadEntry(bookingId, permission.getId(),
                        permission.getSmartLockId(), permission.getValidFrom()))
                .orElse(null);
    }

    private int generateAccessCode() {
        int code;
        do {
            code = 0;
            for (int i = 0; i < 6; i++) {
                code = code * 10 + (1 + secureRandom.nextInt(9)); // Ziffern 1-9
            }
        } while (code / 10000 == 12); // erste zwei Ziffern != 12
        return code;
    }
}
