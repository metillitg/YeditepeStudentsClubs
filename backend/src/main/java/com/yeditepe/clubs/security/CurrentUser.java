package com.yeditepe.clubs.security;

import java.lang.annotation.Documented;
import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/**
 * Controller parametresini, oturumdaki kullanıcının {@code User} profiliyle doldurur
 * (e-posta doğrulaması ve profil varlığı kontrol edilir). Rol şartı için {@link RequireRole} kullanın.
 */
@Documented
@Target(ElementType.PARAMETER)
@Retention(RetentionPolicy.RUNTIME)
public @interface CurrentUser {}
