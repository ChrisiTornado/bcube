package com.bcube.studioservice.service;

import com.bcube.studioservice.service.dto.StudioAccessInfo;
import com.bcube.studioservice.service.dto.response.StudioNameResponse;
import com.bcube.studioservice.service.dto.response.StudioResponse;
import org.springframework.data.domain.Page;

public interface StudioService {
    /** Active cubes only, or every cube when [includeInactive] (admin list). */
    Page<StudioResponse> getStudiosPagination(int page, int size, boolean includeInactive);
    /** One cube with its equipment; [forAdmin] adds the access instructions. */
    StudioResponse getStudioById(long id, boolean forAdmin);

    /** For booking-service: what a customer with a confirmed booking needs to get in. */
    StudioAccessInfo getAccessInfo(long id);

    /** Same as {@link #getStudioById} but without the image gallery (tens of MB of Base64), for
     * service-to-service calls that only need the studio's basic data. */
    StudioResponse getStudioSummaryById(long id);
    Page<StudioNameResponse> getAllStudioNames(int page, int size);
    /** Active cubes only. */
    StudioResponse[] getAllStudios();
}