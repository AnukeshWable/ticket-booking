package com.ticketbooking.common;

import java.io.Serializable;
import java.util.List;
import java.util.function.Function;

import org.springframework.data.domain.Page;

/**
 * Stable JSON shape for paged results. Serializing Spring's PageImpl directly exposes
 * internal fields that can change between versions.
 * Serializable because event listings are cached in Redis.
 */
public record PageResponse<T extends Serializable>(
        List<T> content, int page, int size, long totalElements, int totalPages) implements Serializable {

    public static <T extends Serializable> PageResponse<T> from(Page<T> page) {
        return from(page, Function.identity());
    }

    public static <E, T extends Serializable> PageResponse<T> from(Page<E> page, Function<E, T> mapper) {
        return new PageResponse<>(
                page.getContent().stream().map(mapper).toList(),
                page.getNumber(),
                page.getSize(),
                page.getTotalElements(),
                page.getTotalPages());
    }
}
