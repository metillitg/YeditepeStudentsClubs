package com.yeditepe.clubs.service;

import com.google.firebase.auth.FirebaseAuth;
import com.google.firebase.auth.FirebaseAuthException;
import com.yeditepe.clubs.TestData;
import com.yeditepe.clubs.domain.AttendanceRecord;
import com.yeditepe.clubs.domain.CheckInMethod;
import com.yeditepe.clubs.domain.ClubApplication;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.dto.request.RegisterStudentRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.repository.AttendanceRepository;
import com.yeditepe.clubs.repository.ClubApplicationRepository;
import com.yeditepe.clubs.repository.RsvpRepository;
import com.yeditepe.clubs.repository.UserRepository;
import com.yeditepe.clubs.security.AuthUser;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.InOrder;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.inOrder;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

class AccountServiceTest {
    private final UserRepository users = mock(UserRepository.class);
    private final RsvpRepository rsvps = mock(RsvpRepository.class);
    private final ClubApplicationRepository applications = mock(ClubApplicationRepository.class);
    private final AttendanceRepository attendance = mock(AttendanceRepository.class);
    private final FirebaseAuth firebase = mock(FirebaseAuth.class);
    private final StudentNumberPolicy numbers = new StudentNumberPolicy(users, firebase,
            new com.yeditepe.clubs.config.AppProperties("std.yeditepe.edu.tr", true, "s", ""));
    private final AccountService service = new AccountService(users, rsvps, applications, attendance, firebase, numbers);

    private final User student = TestData.student();
    private final AuthUser auth = new AuthUser(student.id(), student.email(), true);
    private final RegisterStudentRequest request = new RegisterStudentRequest("20215555", " Yeni Ad ", "Hukuk");

    @BeforeEach
    void setUp() {
        when(users.save(any())).thenAnswer(i -> i.getArgument(0));
    }

    private AttendanceRecord record(String id, String userId, String number, String name, CheckInMethod method) {
        return new AttendanceRecord(id, "e1", userId, number, name, TestData.NOW, method);
    }

    @Test
    void updateMovesOwnRecordsToNewNumber() {
        when(attendance.findByUserId(student.id())).thenReturn(List.of(record("r1", student.id(), "20210001", "Demo Öğrenci", CheckInMethod.EVENT_QR)));
        when(applications.findByUserId(student.id())).thenReturn(List.of(
                new ClubApplication("a1", "c1", student.id(), "20210001", "Demo Öğrenci", List.of(), TestData.NOW)));

        User updated = service.updateProfile(student, request);

        assertEquals(new User(student.id(), UserRole.STUDENT, "Yeni Ad", student.email(), "20215555", "Hukuk", null), updated);
        verify(attendance).save(record("r1", student.id(), "20215555", "Yeni Ad", CheckInMethod.EVENT_QR));
        verify(applications).save(new ClubApplication("a1", "c1", student.id(), "20215555", "Yeni Ad", List.of(), TestData.NOW));
    }

    @Test
    void updateDropsOwnRecordWhenNewNumberIsAlreadyOnTheList() {
        when(attendance.findByUserId(student.id())).thenReturn(List.of(record("r1", student.id(), "20210001", "Demo Öğrenci", CheckInMethod.EVENT_QR)));
        when(attendance.save(any())).thenThrow(new DuplicateKeyException("event_student"));
        service.updateProfile(student, request);
        verify(attendance).deleteById("r1");
    }

    @Test
    void updateRejectsNumberOfAnotherStudent() throws Exception {
        com.google.firebase.auth.UserRecord verified = mock(com.google.firebase.auth.UserRecord.class);
        when(verified.isEmailVerified()).thenReturn(true);
        when(firebase.getUser("other")).thenReturn(verified);
        when(users.findByStudentNumber("20215555")).thenReturn(Optional.of(
                new User("other", UserRole.STUDENT, "Başkası", "b@std.yeditepe.edu.tr", "20215555", "", null)));
        ApiException e = assertThrows(ApiException.class, () -> service.updateProfile(student, request));
        assertEquals(HttpStatus.CONFLICT, e.status());
        verify(users, never()).save(any());
    }

    @Test
    void updateWithSameNumberIsAllowed() {
        when(users.findByStudentNumber("20210001")).thenReturn(Optional.of(student));
        assertEquals("Yeni Ad", service.updateProfile(student, new RegisterStudentRequest("20210001", "Yeni Ad", "")).fullName());
    }

    @Test
    void deleteRemovesPersonalDataAndFirebaseAccountLast() throws Exception {
        when(users.findById(student.id())).thenReturn(Optional.of(student));
        when(attendance.findByStudentNumberAndMethod("20210001", CheckInMethod.MANUAL))
                .thenReturn(List.of(record("r2", null, "20210001", "Demo Öğrenci", CheckInMethod.MANUAL)));

        service.delete(auth);

        verify(rsvps).deleteByUserId(student.id());
        verify(applications).deleteByUserId(student.id());
        verify(attendance).deleteByUserId(student.id());
        verify(attendance).save(record("r2", null, "20210001", "", CheckInMethod.MANUAL));   // kulübün kaydı kalır, ad silinir
        InOrder order = inOrder(users, firebase);
        order.verify(users).deleteById(student.id());
        order.verify(firebase).deleteUser(student.id());
    }

    @Test
    void deleteWorksWithoutProfile() throws Exception {
        service.delete(auth);
        verify(firebase).deleteUser(student.id());
    }

    @Test
    void firebaseFailureIsReported() throws Exception {
        doThrow(mock(FirebaseAuthException.class)).when(firebase).deleteUser(student.id());
        assertEquals(HttpStatus.BAD_GATEWAY, assertThrows(ApiException.class, () -> service.delete(auth)).status());
    }

    @Test
    void clubAccountCannotBeDeletedFromTheApp() {
        User club = TestData.club("c1");
        when(users.findById(club.id())).thenReturn(Optional.of(club));
        ApiException e = assertThrows(ApiException.class, () -> service.delete(new AuthUser(club.id(), club.email(), true)));
        assertEquals(HttpStatus.FORBIDDEN, e.status());
        verify(users, never()).deleteById(any());
        verifyNoInteractions(firebase, rsvps, applications, attendance);
    }
}
