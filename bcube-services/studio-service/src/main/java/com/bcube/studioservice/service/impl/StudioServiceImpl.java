package com.bcube.studioservice.service.impl;

import com.bcube.studioservice.persistance.entity.Studio;
import com.bcube.studioservice.persistance.repository.StudioRepository;
import com.bcube.studioservice.service.StudioService;
import com.bcube.studioservice.service.dto.response.StudioNameResponse;
import com.bcube.studioservice.service.dto.response.StudioResponse;
import com.bcube.studioservice.service.dto.StudioAccessInfo;
import lombok.RequiredArgsConstructor;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;


@Service
@RequiredArgsConstructor
public class StudioServiceImpl implements StudioService {
    private final StudioRepository studioRepository;
    private final StudioMapper studioMapper;
    private final StudioImageService studioImageService;

    // In a transaction: legacy rows keep an image as a Postgres large object, readable only there.
    @Transactional(readOnly = true)
    @Override
    public Page<StudioResponse> getStudiosPagination(int page, int size, boolean includeInactive) {
        // Sorted, so pages do not overlap or skip cubes.
        Pageable pageable = PageRequest.of(page, size, Sort.by(Sort.Direction.ASC, "id"));
        Page<Studio> studios = includeInactive
                ? studioRepository.findAll(pageable)
                : studioRepository.findAllByIsActiveTrueAndSmartlockIdNotNull(pageable);
        return new PageImpl<>(studioMapper.toList(studios.getContent()), pageable, studios.getTotalElements());
    }

    @Override
    public StudioResponse getStudioById(long id, boolean forAdmin) {
        Studio studio = findStudio(id);
        return studioMapper.toDetail(studio, studioImageService.imagesOf(id), forAdmin);
    }

    @Override
    public StudioAccessInfo getAccessInfo(long id) {
        return new StudioAccessInfo(findStudio(id).getAccessInstructions());
    }

    @Override
    public StudioResponse getStudioSummaryById(long id) {
        return studioMapper.toSummary(findStudio(id));
    }

    private Studio findStudio(long id) {
        return studioRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Studio mit ID " + id + " nicht gefunden"));
    }

    @Override
    public Page<StudioNameResponse> getAllStudioNames(int page, int size) {
        Sort sort = Sort.by(Sort.Direction.ASC, "name");
        Pageable pageable = PageRequest.of(page, size, sort);
        Page<StudioNameResponse> result = studioRepository.getAllStudioNames(pageable);

        return result;
    }

    // In a transaction: legacy rows keep an image as a Postgres large object, readable only there.
    @Transactional(readOnly = true)
    @Override
    public StudioResponse[] getAllStudios() {
        return studioMapper.toList(studioRepository.findAllByIsActiveTrueAndSmartlockIdNotNull(Sort.by(Sort.Direction.ASC, "id")))
                .toArray(new StudioResponse[0]);
    }
}
