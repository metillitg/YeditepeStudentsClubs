package com.yeditepe.clubs.service;

import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import org.springframework.stereotype.Component;

/**
 * Kaynağa özel yetki kuralları. Rol kontrolü ({@code @RequireRole}) controller sınırında yapılır;
 * "bu kaynak bu kulübe mi ait?" sorusu burada, servislerde cevaplanır.
 */
@Component
public class AccessPolicy {
    /** Kullanıcı bir kulüp hesabı olmalı ve bir kulübe bağlı olmalı. */
    public String requireClubAccount(User user) {
        if (!user.isClub() || user.clubId() == null) throw ApiException.forbidden(ErrorMessages.FORBIDDEN);
        return user.clubId();
    }

    /** Kullanıcı, verilen kulübün hesabı olmalı. */
    public void requireClubOwner(User user, String clubId) {
        if (!user.isClub() || clubId == null || !clubId.equals(user.clubId())) throw ApiException.forbidden(ErrorMessages.FORBIDDEN);
    }
}
