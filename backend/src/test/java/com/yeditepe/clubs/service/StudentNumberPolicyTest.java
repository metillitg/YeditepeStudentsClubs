package com.yeditepe.clubs.service;

import com.google.firebase.auth.AuthErrorCode;
import com.google.firebase.auth.FirebaseAuth;
import com.google.firebase.auth.FirebaseAuthException;
import com.google.firebase.auth.UserRecord;
import com.yeditepe.clubs.TestData;
import com.yeditepe.clubs.config.AppProperties;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** Kural: numara, e-postasını doğrulamış hesaba aittir; doğrulanmamış hesabın tuttuğu numara devredilir. */
class StudentNumberPolicyTest {
    private final UserRepository users = mock(UserRepository.class);
    private final FirebaseAuth firebase = mock(FirebaseAuth.class);

    private StudentNumberPolicy policy(boolean requireVerification) {
        return new StudentNumberPolicy(users, firebase, new AppProperties("std.yeditepe.edu.tr", requireVerification, "s", ""));
    }

    private User holder() {
        return new User("holder", UserRole.STUDENT, "Yanlış Kişi", "yanlis@std.yeditepe.edu.tr", "20210007", "", null);
    }

    private void holderEmailVerified(boolean verified) throws Exception {
        UserRecord record = mock(UserRecord.class);
        when(record.isEmailVerified()).thenReturn(verified);
        when(firebase.getUser("holder")).thenReturn(record);
    }

    @Test
    void freeNumberNeedsNothing() {
        when(users.findByStudentNumber("20210007")).thenReturn(Optional.empty());
        policy(true).claim("20210007", "me");
        verify(users, never()).deleteById(any());
    }

    @Test
    void ownNumberIsNotAConflict() {
        User me = new User("me", UserRole.STUDENT, "Ben", "ben@std.yeditepe.edu.tr", "20210007", "", null);
        when(users.findByStudentNumber("20210007")).thenReturn(Optional.of(me));
        policy(true).claim("20210007", "me");
        verify(users, never()).deleteById(any());
    }

    @Test
    void numberHeldByVerifiedAccountIsProtected() throws Exception {
        when(users.findByStudentNumber("20210007")).thenReturn(Optional.of(holder()));
        holderEmailVerified(true);
        ApiException e = assertThrows(ApiException.class, () -> policy(true).claim("20210007", "me"));
        assertEquals(HttpStatus.CONFLICT, e.status());
        verify(users, never()).deleteById(any());
    }

    @Test
    void numberHeldByUnverifiedAccountIsReleased() throws Exception {
        when(users.findByStudentNumber("20210007")).thenReturn(Optional.of(holder()));
        holderEmailVerified(false);
        policy(true).claim("20210007", "me");
        verify(users).deleteById("holder");
    }

    @Test
    void orphanProfileWithoutFirebaseAccountIsReleased() throws Exception {
        when(users.findByStudentNumber("20210007")).thenReturn(Optional.of(holder()));
        FirebaseAuthException gone = mock(FirebaseAuthException.class);
        when(gone.getAuthErrorCode()).thenReturn(AuthErrorCode.USER_NOT_FOUND);
        when(firebase.getUser("holder")).thenThrow(gone);
        policy(true).claim("20210007", "me");
        verify(users).deleteById("holder");
    }

    @Test
    void otherFirebaseErrorsFailSafeAndKeepTheNumber() throws Exception {
        when(users.findByStudentNumber("20210007")).thenReturn(Optional.of(holder()));
        FirebaseAuthException down = mock(FirebaseAuthException.class);
        when(down.getAuthErrorCode()).thenReturn(AuthErrorCode.CONFIGURATION_NOT_FOUND);
        when(firebase.getUser("holder")).thenThrow(down);
        assertThrows(ApiException.class, () -> policy(true).claim("20210007", "me"));
        verify(users, never()).deleteById(any());
    }

    @Test
    void nothingIsTakenOverWhenVerificationIsNotRequired() throws Exception {
        when(users.findByStudentNumber("20210007")).thenReturn(Optional.of(holder()));
        assertThrows(ApiException.class, () -> policy(false).claim("20210007", "me"));
        verify(users, never()).deleteById(any());
    }

    @Test
    void clubAccountsNeverLoseTheirRecord() throws Exception {
        User club = TestData.club("c1");
        when(users.findByStudentNumber("20210007")).thenReturn(Optional.of(club));
        assertThrows(ApiException.class, () -> policy(true).claim("20210007", "me"));
        verify(users, never()).deleteById(any());
    }
}
