package com.bcube.userservice.alerts;

/** Subject line, headline, what happened and what to do, per kind and language. */
public record OpsAlertTexts(String subject, String title, String text, String todo, String badge, String emoji) {

    public static OpsAlertTexts of(OpsAlertKind kind, boolean english) {
        return switch (kind) {
            case ACCESS_CODE_MISSING -> english
                    ? new OpsAlertTexts("Action needed: no door code", "A booking has no door code",
                    "The booking is paid and confirmed, but the code could not be put on the lock (Nuki not reachable). bcube keeps trying in the background.",
                    "Check Nuki (bridge online? API token valid?). If it does not work out before the start, open the door remotely for the customer.",
                    "Door code", "🔑")
                    : new OpsAlertTexts("Handlungsbedarf: kein Türcode", "Eine Buchung hat keinen Türcode",
                    "Die Buchung ist bezahlt und bestätigt, aber der Code kam nicht aufs Schloss (Nuki nicht erreichbar). bcube versucht es im Hintergrund weiter.",
                    "Nuki prüfen (Bridge online? API-Token gültig?). Klappt es bis zum Beginn nicht, die Tür für die Person aus der Ferne öffnen.",
                    "Türcode", "🔑");
            case ACCESS_REVOKE_FAILED -> english
                    ? new OpsAlertTexts("Action needed: an old code is still on a lock", "An old door code is still active",
                    "A code of a cancelled or finished booking could not be removed from the lock. It may still open the door.",
                    "Delete the code by hand in the Nuki app (Admin → Locks shows all codes).",
                    "Security", "🔐")
                    : new OpsAlertTexts("Handlungsbedarf: alter Code noch am Schloss", "Ein alter Türcode ist noch aktiv",
                    "Ein Code einer stornierten oder beendeten Buchung ließ sich nicht vom Schloss löschen. Er könnte die Tür noch öffnen.",
                    "Den Code in der Nuki-App von Hand löschen (Admin → Schlösser zeigt alle Codes).",
                    "Sicherheit", "🔐");
            case REFUND_FAILED -> english
                    ? new OpsAlertTexts("Action needed: refund failed", "A refund did not go through",
                    "The booking is cancelled, but the money could not be sent back automatically.",
                    "Refund it by hand in the Stripe dashboard and let the customer know.",
                    "Payment", "💸")
                    : new OpsAlertTexts("Handlungsbedarf: Rückerstattung fehlgeschlagen", "Eine Rückerstattung ging nicht durch",
                    "Die Buchung ist storniert, aber das Geld konnte nicht automatisch zurückgezahlt werden.",
                    "Im Stripe-Dashboard von Hand erstatten und der Person Bescheid geben.",
                    "Zahlung", "💸");
            case LOCK_BATTERY_CRITICAL -> english
                    ? new OpsAlertTexts("Lock battery almost empty", "A lock needs new batteries",
                    "The lock reports a critical battery level. When it is empty, no code opens the door.",
                    "Change the batteries soon.",
                    "Lock", "🔋")
                    : new OpsAlertTexts("Schloss-Akku fast leer", "Ein Schloss braucht neue Batterien",
                    "Das Schloss meldet einen kritischen Akkustand. Ist er leer, öffnet kein Code mehr die Tür.",
                    "Batterien bald tauschen.",
                    "Schloss", "🔋");
        };
    }
}
