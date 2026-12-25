package com.yeditepe.clubs.domain;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

/**
 * Kullanıcı profili. {@code id} Firebase uid'idir. Rol ve kulüp bağı yalnızca burada tutulur;
 * istemciden gelen hiçbir değere güvenilmez.
 */
@Document("users")
public record User(@Id String id,
                   UserRole role,
                   String fullName,
                   String email,
                   @Indexed(unique = true, sparse = true) String studentNumber,
                   String department,
                   String clubId) {

    public boolean isStudent() { return role == UserRole.STUDENT; }

    public boolean isClub() { return role == UserRole.CLUB; }
}
