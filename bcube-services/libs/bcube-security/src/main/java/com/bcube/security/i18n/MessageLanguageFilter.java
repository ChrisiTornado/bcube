package com.bcube.security.i18n;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.HttpHeaders;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.util.ContentCachingResponseWrapper;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;
import tools.jackson.databind.node.ObjectNode;

import java.io.IOException;
import java.nio.charset.StandardCharsets;

/**
 * For a request with {@code Accept-Language: en}, translates the {@code message} of the JSON
 * answer (and a booking's {@code data.warning}) into English via {@link Messages}. Every service's
 * ApiResponse has that shape, so the services themselves stay German-only. Other requests pass
 * through untouched.
 */
public class MessageLanguageFilter extends OncePerRequestFilter {

    private static final JsonMapper JSON = JsonMapper.builder().build();

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        if (!Messages.ENGLISH.equals(Messages.language(request.getHeader(HttpHeaders.ACCEPT_LANGUAGE)))) {
            chain.doFilter(request, response);
            return;
        }
        ContentCachingResponseWrapper wrapper = new ContentCachingResponseWrapper(response);
        try {
            chain.doFilter(request, wrapper);
            translateBody(wrapper);
        } finally {
            wrapper.copyBodyToResponse();
        }
    }

    private static void translateBody(ContentCachingResponseWrapper wrapper) throws IOException {
        String type = wrapper.getContentType();
        if (type == null || !type.contains("json") || wrapper.getContentSize() == 0) return;
        JsonNode root;
        try {
            root = JSON.readTree(wrapper.getContentAsByteArray());
        } catch (RuntimeException notJson) {
            return;
        }
        if (!(root instanceof ObjectNode body)) return;
        boolean changed = translateField(body, "message");
        if (body.get("data") instanceof ObjectNode data) {
            changed |= translateField(data, "warning");
        }
        if (!changed) return;
        byte[] translated = JSON.writeValueAsString(body).getBytes(StandardCharsets.UTF_8);
        wrapper.resetBuffer();
        wrapper.setCharacterEncoding(StandardCharsets.UTF_8.name());
        wrapper.getOutputStream().write(translated);
    }

    private static boolean translateField(ObjectNode node, String field) {
        JsonNode value = node.get(field);
        if (value == null || !value.isString()) return false;
        String german = value.asString();
        String english = Messages.translate(german, Messages.ENGLISH);
        if (english.equals(german)) return false;
        node.put(field, english);
        return true;
    }
}
