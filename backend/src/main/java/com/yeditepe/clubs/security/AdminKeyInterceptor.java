package com.yeditepe.clubs.security;

import com.yeditepe.clubs.config.AppProperties;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

/**
 * /api/admin/** uç noktalarını {@code X-Admin-Key} başlığı ile korur.
 * {@code ADMIN_KEY} tanımlı değilse bu uç noktalar tamamen kapalıdır (404).
 */
@Component
public class AdminKeyInterceptor implements HandlerInterceptor {
    private final AppProperties props;

    public AdminKeyInterceptor(AppProperties props) {
        this.props = props;
    }

    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
        String configured = props.adminKey();
        if (configured == null || configured.isBlank()) throw ApiException.notFound(ErrorMessages.NOT_FOUND);

        String provided = request.getHeader("X-Admin-Key");
        if (provided == null || !MessageDigest.isEqual(
                provided.getBytes(StandardCharsets.UTF_8), configured.getBytes(StandardCharsets.UTF_8))) {
            throw ApiException.forbidden(ErrorMessages.ADMIN_KEY_INVALID);
        }
        return true;
    }
}
