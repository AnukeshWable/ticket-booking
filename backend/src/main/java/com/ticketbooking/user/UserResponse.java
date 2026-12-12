package com.ticketbooking.user;

import java.io.Serializable;
import java.time.Instant;

public record UserResponse(Long id, String name, String email, Role role, Instant createdAt) implements Serializable {

    public static UserResponse from(User user) {
        return new UserResponse(user.getId(), user.getName(), user.getEmail(), user.getRole(), user.getCreatedAt());
    }
}
