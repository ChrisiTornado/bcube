package com.bcube.userservice.light;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface LightProfileChangeRepository extends JpaRepository<LightProfileChange, Long> {
    List<LightProfileChange> findAllByUserIdOrderByChangedAtAsc(Long userId);
}
