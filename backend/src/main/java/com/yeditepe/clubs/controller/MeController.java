package com.yeditepe.clubs.controller;

import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.dto.request.RegisterStudentRequest;
import com.yeditepe.clubs.dto.response.TokenResponse;
import com.yeditepe.clubs.dto.response.UserResponse;
import com.yeditepe.clubs.security.AuthUser;
import com.yeditepe.clubs.security.CurrentUser;
import com.yeditepe.clubs.security.QrTokenService;
import com.yeditepe.clubs.security.RequireRole;
import com.yeditepe.clubs.service.AccountService;
import com.yeditepe.clubs.service.UserService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** Oturumdaki kullanıcının kendi profili ve kimlik QR'ı. */
@RestController
@RequestMapping("/api/me")
public class MeController {
    private final UserService users;
    private final AccountService accounts;
    private final QrTokenService tokens;

    public MeController(UserService users, AccountService accounts, QrTokenService tokens) {
        this.users = users;
        this.accounts = accounts;
        this.tokens = tokens;
    }

    /** Kayıtlı değilse 404 döner; istemci profil tamamlama ekranını açar. */
    @GetMapping
    UserResponse me(@CurrentUser User user) {
        return UserResponse.from(user);
    }

    /** Henüz profili olmayan kullanıcı çağırdığı için yalnızca token kimliği ({@link AuthUser}) gerekir. */
    @PostMapping("/register")
    UserResponse register(AuthUser auth, @Valid @RequestBody RegisterStudentRequest request) {
        return UserResponse.from(users.registerStudent(auth, request));
    }

    @RequireRole(UserRole.STUDENT)
    @PutMapping
    UserResponse update(@CurrentUser User student, @Valid @RequestBody RegisterStudentRequest request) {
        return UserResponse.from(accounts.updateProfile(student, request));
    }

    /** Profili olmayan hesap da silinebilsin diye yalnızca token kimliği gerekir. */
    @DeleteMapping
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void delete(AuthUser auth) {
        accounts.delete(auth);
    }

    /** Kulübün okutacağı kısa ömürlü öğrenci QR token'ı. */
    @RequireRole(UserRole.STUDENT)
    @GetMapping("/qr-token")
    TokenResponse qrToken(@CurrentUser User student) {
        return new TokenResponse(tokens.studentToken(student.id()));
    }
}
