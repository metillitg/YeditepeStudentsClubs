package com.yeditepe.clubs.service;

import com.yeditepe.clubs.TestData;
import com.yeditepe.clubs.config.AppProperties;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.dto.request.RegisterStudentRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.repository.UserRepository;
import com.yeditepe.clubs.security.AuthUser;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;
import org.springframework.http.HttpStatus;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class UserServiceTest {
    @Mock UserRepository users;
    @Mock StudentNumberPolicy numbers;

    private UserService service(boolean requireVerification) {
        return new UserService(users, new AppProperties("std.yeditepe.edu.tr", requireVerification, "s", ""), numbers);
    }

    private static RegisterStudentRequest body() { return new RegisterStudentRequest(" 20210007 ", "  Ayşe Yılmaz ", " Mimarlık "); }

    @Test
    void registerAcceptsNameBasedSchoolEmailAndUsesNumberFromRequest() {
        when(users.findById("uid-1")).thenReturn(Optional.empty());
        when(users.findByStudentNumber("20210007")).thenReturn(Optional.empty());
        when(users.save(any())).thenAnswer(i -> i.getArgument(0));

        User u = service(true).registerStudent(new AuthUser("uid-1", "Ayse.Yilmaz@STD.yeditepe.edu.tr", false), body());

        assertEquals("20210007", u.studentNumber());
        assertEquals("ayse.yilmaz@std.yeditepe.edu.tr", u.email());   // e-posta token'dan, küçük harfle
        assertEquals(UserRole.STUDENT, u.role());
        assertEquals("Ayşe Yılmaz", u.fullName());
        assertEquals("Mimarlık", u.department());
        assertNull(u.clubId());
    }

    @Test
    void registerRejectsOtherDomains() {
        when(users.findById("uid-1")).thenReturn(Optional.empty());
        ApiException e = assertThrows(ApiException.class,
                () -> service(true).registerStudent(new AuthUser("uid-1", "ayse.yilmaz@gmail.com", true), body()));
        assertEquals(HttpStatus.FORBIDDEN, e.status());
        verify(users, never()).save(any());
    }

    @Test
    void registerRejectsEmailWithoutLocalPart() {
        when(users.findById("uid-1")).thenReturn(Optional.empty());
        assertThrows(ApiException.class,
                () -> service(true).registerStudent(new AuthUser("uid-1", "@std.yeditepe.edu.tr", true), body()));
    }

    @Test
    void registerRejectsInvalidStudentNumber() {
        when(users.findById("uid-1")).thenReturn(Optional.empty());
        for (String bad : new String[]{"abc", "1234567", "12345678901234567", ""}) {
            ApiException e = assertThrows(ApiException.class, () -> service(true).registerStudent(
                    new AuthUser("uid-1", "ayse.yilmaz@std.yeditepe.edu.tr", true), new RegisterStudentRequest(bad, "Ayşe", "")), bad);
            assertEquals(HttpStatus.BAD_REQUEST, e.status(), bad);
        }
    }

    @Test
    void registerClaimsTheNumberThroughThePolicyBeforeSaving() {
        when(users.findById("uid-1")).thenReturn(Optional.empty());
        when(users.save(any())).thenAnswer(i -> i.getArgument(0));
        service(true).registerStudent(new AuthUser("uid-1", "ayse.yilmaz@std.yeditepe.edu.tr", true), body());
        org.mockito.InOrder order = org.mockito.Mockito.inOrder(numbers, users);
        order.verify(numbers).claim("20210007", "uid-1");
        order.verify(users).save(any());
    }

    @Test
    void registerIsRejectedWhenThePolicyRefusesTheNumber() {
        when(users.findById("uid-1")).thenReturn(Optional.empty());
        org.mockito.Mockito.doThrow(ApiException.conflict("dolu")).when(numbers).claim("20210007", "uid-1");
        ApiException e = assertThrows(ApiException.class,
                () -> service(true).registerStudent(new AuthUser("uid-1", "ayse.yilmaz@std.yeditepe.edu.tr", true), body()));
        assertEquals(HttpStatus.CONFLICT, e.status());
        verify(users, never()).save(any());
    }

    @Test
    void registerIsIdempotentForExistingProfile() {
        User existing = TestData.student();
        when(users.findById("uid-student")).thenReturn(Optional.of(existing));
        assertSame(existing, service(true).registerStudent(new AuthUser("uid-student", "x@y.z", false), body()));
        verify(users, never()).save(any());
    }

    @Test
    void requireProfileDemandsVerifiedEmailWhenEnabled() {
        ApiException e = assertThrows(ApiException.class,
                () -> service(true).requireProfile(new AuthUser("uid-student", "20210001@std.yeditepe.edu.tr", false)));
        assertEquals(HttpStatus.FORBIDDEN, e.status());
    }

    @Test
    void requireProfileSkipsVerificationWhenDisabled() {
        User u = TestData.student();
        when(users.findById("uid-student")).thenReturn(Optional.of(u));
        assertSame(u, service(false).requireProfile(new AuthUser("uid-student", "x", false)));
    }

    @Test
    void requireProfileWithoutProfileIs404() {
        when(users.findById("ghost")).thenReturn(Optional.empty());
        ApiException e = assertThrows(ApiException.class, () -> service(true).requireProfile(new AuthUser("ghost", "x", true)));
        assertEquals(HttpStatus.NOT_FOUND, e.status());
    }
}
