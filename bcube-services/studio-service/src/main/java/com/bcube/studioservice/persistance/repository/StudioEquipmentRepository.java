package com.bcube.studioservice.persistance.repository;

import com.bcube.studioservice.persistance.entity.StudioEquipment;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

import java.util.List;

public interface StudioEquipmentRepository extends JpaRepository<StudioEquipment, Long> {

    List<StudioEquipment> findByStudioIdOrderByPositionAsc(Long studioId);

    @Modifying(flushAutomatically = true, clearAutomatically = true)
    @Query("delete from StudioEquipment e where e.studioId = :studioId")
    void deleteByStudioId(Long studioId);
}
