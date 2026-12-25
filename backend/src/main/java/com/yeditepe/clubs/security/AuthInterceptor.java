package com.yeditepe.clubs.security;

import com.google.firebase.auth.FirebaseAuth;
import com.google.firebase.auth.FirebaseAuthException;
import com.google.firebase.auth.FirebaseToken;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

/**
 * Her /api isteğinde {@code Authorization: Bearer <Firebase ID token>} başlığını doğrular ve
 * kimliği ({@link AuthUser}) isteğe ekler. Profil/rol yüklemesi burada değil,
 * {@link CurrentUserArgumentResolver} içinde yapılır.
 */
@Component
public class AuthInterceptor implements HandlerInterceptor {
    public static final String ATTRIBUTE = "authUser";

    private final FirebaseAuth firebaseAuth;

    public AuthInterceptor(FirebaseAuth firebaseAuth) {
        this.firebaseAuth = firebaseAuth;
    }

    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
        String header = request.getHeader("Authorization");
        if (header == null || !header.startsWith("Bearer ")) {
            throw ApiException.unauthorized(ErrorMessages.SESSION_REQUIRED);
        }
        try {
            // İmza/süre yerel doğrulanır (ağ çağrısı yok). Token ömrü 1 saattir; anında iptal gerekirse
            // verifyIdToken(token, true) kullanın (her istekte Firebase'e bir çağrı yapar).
            FirebaseToken token = firebaseAuth.verifyIdToken(header.substring(7).trim());
            request.setAttribute(ATTRIBUTE, new AuthUser(token.getUid(), token.getEmail(), token.isEmailVerified()));
            return true;
        } catch (FirebaseAuthException | IllegalArgumentException e) {
            throw ApiException.unauthorized(ErrorMessages.SESSION_INVALID);
        }
    }
}
