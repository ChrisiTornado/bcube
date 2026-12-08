package com.bcube.studioservice.persistance.entity;

/**
 * The groups equipment is shown in, in this order. The labels go to the web and the app with the
 * studio rules, so neither keeps its own list.
 */
public enum EquipmentCategory {
    MICROPHONE("Mikrofone"),
    INTERFACE("Interfaces & Wandler"),
    MONITORING("Abhöre"),
    HEADPHONES("Kopfhörer"),
    INSTRUMENT("Instrumente"),
    OUTBOARD("Outboard & Effekte"),
    SOFTWARE("Software"),
    ROOM("Raum & Akustik"),
    OTHER("Sonstiges");

    private final String label;

    EquipmentCategory(String label) {
        this.label = label;
    }

    public String label() {
        return label;
    }
}
