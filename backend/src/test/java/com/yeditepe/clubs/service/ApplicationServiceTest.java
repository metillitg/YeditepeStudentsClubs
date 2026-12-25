package com.yeditepe.clubs.service;

import com.yeditepe.clubs.TestData;
import com.yeditepe.clubs.domain.Answer;
import com.yeditepe.clubs.domain.Club;
import com.yeditepe.clubs.domain.ClubApplication;
import com.yeditepe.clubs.domain.JoinForm;
import com.yeditepe.clubs.domain.JoinFormField;
import com.yeditepe.clubs.domain.JoinFormMode;
import com.yeditepe.clubs.domain.OrganizerKind;
import com.yeditepe.clubs.dto.request.AnswerRequest;
import com.yeditepe.clubs.dto.request.SubmitApplicationRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.repository.ClubApplicationRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.lenient;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ApplicationServiceTest {
    @Mock ClubApplicationRepository applications;
    @Mock ClubService clubs;
    private ApplicationService service;

    @BeforeEach
    void setUp() {
        service = new ApplicationService(applications, clubs, new AccessPolicy(), TestData.clockAt(TestData.NOW));
        JoinForm form = new JoinForm(JoinFormMode.BUILT_IN, "", List.of(
                new JoinFormField("f1", "Açıkla", true), new JoinFormField("f2", "Açıkla", true)));
        lenient().when(clubs.require("c1")).thenReturn(new Club("c1", "Kulüp", OrganizerKind.CLUB, "", "", "", "#2F5BEA", "star.fill", "", "", form));
    }

    @Test
    void questionsWithSameLabelKeepTheirOwnAnswers() {
        service.submit(TestData.student(), "c1", new SubmitApplicationRequest(List.of(
                new AnswerRequest("f2", " ikinci "), new AnswerRequest("f1", "birinci"))));

        ArgumentCaptor<ClubApplication> saved = ArgumentCaptor.forClass(ClubApplication.class);
        verify(applications).save(saved.capture());
        assertEquals(List.of(new Answer("f1", "Açıkla", "birinci"), new Answer("f2", "Açıkla", "ikinci")), saved.getValue().answers());
    }

    @Test
    void missingRequiredAnswerIs400() {
        ApiException e = assertThrows(ApiException.class, () -> service.submit(TestData.student(), "c1",
                new SubmitApplicationRequest(List.of(new AnswerRequest("f1", "birinci")))));
        assertEquals(HttpStatus.BAD_REQUEST, e.status());
        verify(applications, never()).save(any());
    }

    // ---- Başvuru silme (kulüp) ----

    private ClubApplication application(String id, String clubId) {
        return new ClubApplication(id, clubId, "uid-student", "20210001", "Demo Öğrenci", List.of(), TestData.NOW);
    }

    @Test
    void clubDeletesItsOwnApplication() {
        when(applications.findById("a1")).thenReturn(java.util.Optional.of(application("a1", "c1")));
        service.delete(TestData.club("c1"), "c1", "a1");
        verify(applications).deleteById("a1");
    }

    @Test
    void otherClubCannotDeleteApplication() {
        ApiException e = assertThrows(ApiException.class, () -> service.delete(TestData.club("c2"), "c1", "a1"));
        assertEquals(HttpStatus.FORBIDDEN, e.status());
        verify(applications, never()).deleteById(any());
    }

    @Test
    void studentCannotDeleteApplication() {
        assertThrows(ApiException.class, () -> service.delete(TestData.student(), "c1", "a1"));
        verify(applications, never()).deleteById(any());
    }

    @Test
    void applicationOfAnotherClubIsNotFoundThroughThisClubsPath() {
        when(applications.findById("a9")).thenReturn(java.util.Optional.of(application("a9", "c2")));
        ApiException e = assertThrows(ApiException.class, () -> service.delete(TestData.club("c1"), "c1", "a9"));
        assertEquals(HttpStatus.NOT_FOUND, e.status());
        verify(applications, never()).deleteById(any());
    }

    @Test
    void unknownApplicationIs404() {
        when(applications.findById("nope")).thenReturn(java.util.Optional.empty());
        ApiException e = assertThrows(ApiException.class, () -> service.delete(TestData.club("c1"), "c1", "nope"));
        assertEquals(HttpStatus.NOT_FOUND, e.status());
    }
}
