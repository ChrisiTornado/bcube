package com.bcube.paymentservice;

import com.bcube.security.test.TestJwtConfiguration;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.testcontainers.postgresql.PostgreSQLContainer;

/**
 * Starts a throwaway Postgres for the test run and points the datasource at it (@ServiceConnection
 * overrides the localhost URL in application.properties), so the Flyway migrations and the JPA
 * mapping are verified against a real database without any local setup beyond Docker.
 */
@TestConfiguration(proxyBeanMethods = false)
// Trust the RS256 test tokens from bcube-security-test (no running user-service needed).
@Import(TestJwtConfiguration.class)
public class TestcontainersConfiguration {

    @Bean
    @ServiceConnection
    PostgreSQLContainer postgres() {
        return new PostgreSQLContainer("postgres:17");
    }
}
