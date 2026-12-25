package com.yeditepe.clubs.dto.response;

import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;

/** iOS {@code AppUser} ile birebir. */
public record UserResponse(String id,
                           UserRole role,
                           String fullName,
                           String email,
                           String studentNumber,
                           String department,
                           String clubId) implements BaseResponse {

    public static UserResponse from(User u) {
        return new UserResponse(u.id(), u.role(), u.fullName(), u.email(), u.studentNumber(), u.department(), u.clubId());
    }
}
