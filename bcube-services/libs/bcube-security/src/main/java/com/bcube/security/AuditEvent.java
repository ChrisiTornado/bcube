package com.bcube.security;

/**
 * One admin action for the audit log, e.g. actor 1, "STUDIO_UPDATED", "STUDIO", "3", "Cube
 * „Hauptbahnhof“ geändert". The time is set where it is stored.
 *
 * @param actorId    the admin's user id (null when no one is signed in, e.g. a job)
 * @param action     what happened, a stable code (UPPER_SNAKE)
 * @param targetType what it happened to (STUDIO, USER, BOOKING, PAYMENT, VOUCHER, INCIDENT)
 * @param targetId   which one
 * @param summary    a short German sentence for the admin list
 */
public record AuditEvent(Long actorId, String action, String targetType, String targetId, String summary) {
}
