package com.yeditepe.clubs.controller;

import com.yeditepe.clubs.TestData;
import com.yeditepe.clubs.domain.Club;
import com.yeditepe.clubs.domain.JoinForm;
import com.yeditepe.clubs.domain.JoinFormField;
import com.yeditepe.clubs.domain.JoinFormMode;
import com.yeditepe.clubs.domain.OrganizerKind;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.config.ResponseEnvelopeAdvice;
import com.yeditepe.clubs.exception.GlobalExceptionHandler;
import com.yeditepe.clubs.security.AuthInterceptor;
import com.yeditepe.clubs.security.AuthUser;
import com.yeditepe.clubs.security.CurrentUserArgumentResolver;
import com.yeditepe.clubs.service.ClubService;
import com.yeditepe.clubs.service.EventService;
import com.yeditepe.clubs.service.PlanService;
import com.yeditepe.clubs.service.UserService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.http.converter.json.MappingJackson2HttpMessageConverter;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.SerializationFeature;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;

import java.time.Instant;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * iOS uygulamasının beklediği JSON sözleşmesini (alan adları, tarih biçimi, hata gövdesi, HTTP kodları)
 * Mongo/Firebase olmadan, yalnızca web katmanıyla doğrular.
 */
class ApiContractTest {
    private final ClubService clubs = mock(ClubService.class);
    private final EventService events = mock(EventService.class);
    private final UserService users = mock(UserService.class);
    private final PlanService plans = mock(PlanService.class);
    private MockMvc mvc;

    @BeforeEach
    void setUp() {
        ObjectMapper mapper = new ObjectMapper()
                .registerModule(new JavaTimeModule())
                .disable(SerializationFeature.WRITE_DATES_AS_TIMESTAMPS);
        AuthUser auth = new AuthUser("uid-club", "k@kulup.example", true);
        when(users.requireProfile(auth)).thenReturn(TestData.club("c1"));

        mvc = MockMvcBuilders
                .standaloneSetup(new ClubController(clubs), new EventController(events, plans))
                .setCustomArgumentResolvers(new CurrentUserArgumentResolver(users))
                .setControllerAdvice(new GlobalExceptionHandler(), new ResponseEnvelopeAdvice())
                .setMessageConverters(new MappingJackson2HttpMessageConverter(mapper))
                .build();
        this.auth = auth;
    }

    private AuthUser auth;

    private org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder authed(
            org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder b) {
        return b.requestAttr(AuthInterceptor.ATTRIBUTE, auth);
    }

    @Test
    void clubJsonUsesIsRequiredAndLinkURLNames() throws Exception {
        Club club = new Club("c1", "Bilgisayar", OrganizerKind.CLUB, "Teknoloji", null, "Hakkında", "#2F5BEA", "laptopcomputer",
                null, "k@kulup.example",
                new JoinForm(JoinFormMode.BUILT_IN, null, List.of(new JoinFormField("f1", "Neden?", true))));
        when(clubs.list()).thenReturn(List.of(club));

        mvc.perform(authed(get("/api/clubs")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].kind").value("club"))
                .andExpect(jsonPath("$.data[0].tagline").value(""))                       // null → ""
                .andExpect(jsonPath("$.data[0].joinForm.mode").value("builtIn"))
                .andExpect(jsonPath("$.data[0].joinForm.linkURL").value(""))
                .andExpect(jsonPath("$.data[0].joinForm.fields[0].isRequired").value(true));
    }

    @Test
    void eventsUseIso8601StringsAndLowercaseCategory() throws Exception {
        when(events.list()).thenReturn(List.of(
                TestData.event("e1", "c1", Instant.parse("2026-12-01T10:00:00Z"), Instant.parse("2026-12-01T11:00:00Z"))));

        when(plans.remainingCapacities(any())).thenReturn(java.util.Map.of("e1", 3));
        mvc.perform(authed(get("/api/events")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].remainingCapacity").value(3))
                .andExpect(jsonPath("$.data[0].startDate").value("2026-12-01T10:00:00Z"))
                .andExpect(jsonPath("$.data[0].category").doesNotExist());
    }

    @Test
    void validationErrorsUseErrorEnvelopeWith400() throws Exception {
        mvc.perform(authed(post("/api/events")).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"\",\"location\":\"Amfi\",\"startDate\":\"2026-12-01T10:00:00Z\",\"endDate\":\"2026-12-01T11:00:00Z\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("Başlık gerekli."));
    }

    @Test
    void capacityMustBePositive() throws Exception {
        mvc.perform(authed(post("/api/events")).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"A\",\"location\":\"Amfi\",\"startDate\":\"2026-12-01T10:00:00Z\",\"endDate\":\"2026-12-01T11:00:00Z\",\"capacity\":0}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("Kota en az 1 kişi olmalı."));
    }

    @Test
    void createReturns201() throws Exception {
        User actor = TestData.club("c1");
        when(events.create(any(), any())).thenReturn(
                TestData.event("e9", actor.clubId(), Instant.parse("2026-12-01T10:00:00Z"), Instant.parse("2026-12-01T11:00:00Z")));

        mvc.perform(authed(post("/api/events")).contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"Hackathon\",\"location\":\"Amfi\",\"startDate\":\"2026-12-01T10:00:00Z\",\"endDate\":\"2026-12-01T11:00:00Z\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.id").value("e9"));
    }

    @Test
    void errorsStayOutsideTheEnvelope() throws Exception {
        mvc.perform(authed(post("/api/events")).contentType(MediaType.APPLICATION_JSON).content("{\"title\":\"\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.data").doesNotExist())
                .andExpect(jsonPath("$.error").exists());
    }

    @Test
    void malformedJsonIs400WithErrorEnvelope() throws Exception {
        mvc.perform(authed(post("/api/events")).contentType(MediaType.APPLICATION_JSON).content("{not json"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").exists());
    }
}
