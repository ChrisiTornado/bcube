import { DiscountType } from '@models/responses/payment/voucher-response';

/** POST /api/admin/payments/vouchers - exactly one discount value, matching the type. */
export interface CreateVoucherRequest {
    code: string;
    name: string;
    discountType: DiscountType;
    discountPercentage?: number;
    discountAmountCents?: number;
    discountHours?: number;
    maxRedemptionsPerUser: number;
    maxRedemptionsTotal?: number;
    expiresAt?: string;
    requiresCardVerification: boolean;
}
