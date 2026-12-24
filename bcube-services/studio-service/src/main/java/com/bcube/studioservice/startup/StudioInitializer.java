package com.bcube.studioservice.startup;

import com.bcube.studioservice.persistance.entity.Studio;
import com.bcube.studioservice.persistance.entity.StudioEquipment;
import com.bcube.studioservice.persistance.repository.StudioEquipmentRepository;
import com.bcube.studioservice.persistance.repository.StudioRepository;
import com.bcube.studioservice.service.impl.StudioImageService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.io.IOException;
import java.util.stream.IntStream;

@Slf4j
@Component
@Order(1)
public class StudioInitializer implements CommandLineRunner {

    @Autowired
    private StudioRepository studioRepository;

    @Autowired
    private StudioImageService studioImageService;

    @Autowired
    private StudioEquipmentRepository equipmentRepository;

    /** Fills an empty database with the demo cubes of {@link StudioSeedData}; all or nothing. */
    @Override
    @Transactional
    public void run(String... args) {
        if (studioRepository.count() > 0) {
            log.info("Studios bereits vorhanden - Initialisierung übersprungen.");
            return;
        }
        StudioSeedData.CUBES.forEach(this::create);
        log.info("{} Studios erfolgreich erstellt.", StudioSeedData.CUBES.size());
    }

    private void create(StudioSeedData.Cube cube) {
        Studio studio = studioRepository.save(Studio.builder()
                .smartlockId(cube.smartlockId())
                .name(cube.name())
                .description(cube.description())
                .street(cube.street()).plz(cube.plz()).city("Wien").country("Österreich")
                .latitude(cube.latitude()).longitude(cube.longitude())
                .capacity(cube.capacity()).sizeSqm(cube.sizeSqm())
                .houseRules(cube.houseRules()).accessInstructions(cube.accessInstructions())
                .isActive(true).hourlyRateCents(cube.hourlyRateCents()).build());
        studioImageService.replaceImages(studio.getId(), cube.images().stream().map(file -> loadImage("logos/" + file)).toList());
        equipmentRepository.saveAll(IntStream.range(0, cube.equipment().size())
                .mapToObj(position -> StudioEquipment.builder()
                        .studioId(studio.getId())
                        .position(position)
                        .category(cube.equipment().get(position).category())
                        .name(cube.equipment().get(position).name())
                        .build())
                .toList());
    }

    private byte[] loadImage(String path) {
        try (var inputStream = getClass().getClassLoader().getResourceAsStream(path)) {
            if (inputStream == null) {
                throw new IOException("Resource not found: " + path);
            }
            return inputStream.readAllBytes();
        } catch (IOException e) {
            throw new RuntimeException("Bild konnte nicht geladen werden: " + path, e);
        }
    }
}
