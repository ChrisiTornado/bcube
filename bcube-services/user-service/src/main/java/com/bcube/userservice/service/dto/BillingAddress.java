package com.bcube.userservice.service.dto;

import jakarta.validation.constraints.Size;

/**
 * Optional billing details for the invoice. All empty = none. An address is all four of street,
 * postcode, city and country, or none of them (checked in UserServiceImpl).
 */
public record BillingAddress(
        @Size(max = 100, message = "Firma darf höchstens 100 Zeichen lang sein") String company,
        @Size(max = 20, message = "UID-Nummer darf höchstens 20 Zeichen lang sein") String vatId,
        @Size(max = 100, message = "Straße darf höchstens 100 Zeichen lang sein") String street,
        @Size(max = 10, message = "PLZ darf höchstens 10 Zeichen lang sein") String plz,
        @Size(max = 60, message = "Ort darf höchstens 60 Zeichen lang sein") String city,
        @Size(max = 60, message = "Land darf höchstens 60 Zeichen lang sein") String country
) {
}
