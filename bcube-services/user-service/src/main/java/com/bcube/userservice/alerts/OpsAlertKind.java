package com.bcube.userservice.alerts;

/**
 * What went wrong. Each kind has its own subject and text in German and English
 * ({@link OpsAlertTexts}) and says what to do about it.
 */
public enum OpsAlertKind {
    /** A paid booking still has no door code (Nuki unreachable); retried in the background. */
    ACCESS_CODE_MISSING,
    /** An old door code could not be removed from a lock: it may still open the door. */
    ACCESS_REVOKE_FAILED,
    /** A refund to the customer failed; it has to be done by hand in Stripe. */
    REFUND_FAILED,
    /** A lock's battery is almost empty. */
    LOCK_BATTERY_CRITICAL
}
