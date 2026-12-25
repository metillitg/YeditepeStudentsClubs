package com.yeditepe.clubs.security;

import com.yeditepe.clubs.domain.UserRole;

import java.lang.annotation.Documented;
import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/**
 * Controller metodunu belirli bir role kısıtlar. Rol, istemciden değil MongoDB'deki kullanıcı kaydından okunur.
 * Kontrol, {@code @CurrentUser User} parametresi çözülürken {@link CurrentUserArgumentResolver} tarafından yapılır.
 * Kaynağa özel sahiplik kontrolü (ör. "bu etkinlik bu kulübün mü?") servis katmanındadır.
 */
@Documented
@Target(ElementType.METHOD)
@Retention(RetentionPolicy.RUNTIME)
public @interface RequireRole {
    UserRole value();
}
