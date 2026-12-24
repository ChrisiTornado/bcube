package com.bcube.studioservice.startup;

import com.bcube.security.util.ValidationPatterns;
import com.bcube.studioservice.service.impl.StudioImageProcessor;
import org.junit.jupiter.api.Test;

import java.io.IOException;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

class StudioSeedDataTest {

    @Test
    void sixDifferentCubes() {
        List<StudioSeedData.Cube> cubes = StudioSeedData.CUBES;

        assertThat(cubes).hasSize(6);
        assertThat(cubes).extracting(StudioSeedData.Cube::smartlockId).doesNotHaveDuplicates();
        assertThat(cubes).extracting(StudioSeedData.Cube::name).doesNotHaveDuplicates();
        assertThat(cubes).extracting(StudioSeedData.Cube::description).doesNotHaveDuplicates();
        assertThat(cubes).extracting(StudioSeedData.Cube::hourlyRateCents).doesNotHaveDuplicates();
        // Five photos, six cubes: every order differs, and each photo is a cover at least once.
        assertThat(cubes).extracting(StudioSeedData.Cube::images).doesNotHaveDuplicates();
        assertThat(cubes.stream().map(cube -> cube.images().getFirst()).distinct()).hasSize(5);
    }

    @Test
    void eachCubePassesTheRulesOfTheAdminForm() {
        for (StudioSeedData.Cube cube : StudioSeedData.CUBES) {
            assertThat(cube.name()).hasSizeLessThanOrEqualTo(50).matches(ValidationPatterns.LINE);
            assertThat(cube.street()).hasSizeLessThanOrEqualTo(50).matches(ValidationPatterns.LINE);
            assertThat(cube.description()).hasSizeLessThanOrEqualTo(1000);
            assertThat(cube.houseRules()).isNotBlank().hasSizeLessThanOrEqualTo(2000);
            assertThat(cube.accessInstructions()).isNotBlank().hasSizeLessThanOrEqualTo(2000);
            assertThat(cube.equipment()).isNotEmpty().allSatisfy(item -> assertThat(item.name()).hasSizeLessThanOrEqualTo(100));
            assertThat(cube.images()).hasSize(5).doesNotHaveDuplicates();
        }
    }

    @Test
    void everyImageCanBeRead() throws IOException {
        StudioImageProcessor processor = new StudioImageProcessor();
        for (String file : StudioSeedData.CUBES.stream().flatMap(cube -> cube.images().stream()).distinct().toList()) {
            try (var stream = getClass().getClassLoader().getResourceAsStream("logos/" + file)) {
                assertThat(stream).as(file).isNotNull();
                assertThat(processor.process(stream.readAllBytes()).full()).as(file).isNotEmpty();
            }
        }
    }
}
