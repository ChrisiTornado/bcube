package com.bcube.paymentservice.service.dto.request;

import com.bcube.security.util.ValidationPatterns;
import com.bcube.paymentservice.persistance.entity.DiscountType;
import jakarta.validation.constraints.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.Instant;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class CreateVoucherRequest {
    @NotBlank
    @Pattern(regexp = ValidationPatterns.VOUCHER_CODE, message = ValidationPatterns.VOUCHER_CODE_MESSAGE)
    private String code;

    @NotBlank
    @Pattern(regexp = ValidationPatterns.LINE, message = ValidationPatterns.LINE_MESSAGE)
    private String name;

    @NotNull
    private DiscountType discountType;

    @Min(1)
    @Max(100)
    private Integer discountPercentage;

    @Positive
    private Integer discountAmountCents;

    @NotNull
    @Positive
    private Integer maxRedemptionsPerUser;

    @Positive
    private Integer maxRedemptionsTotal;

    private Instant expiresAt;
}
