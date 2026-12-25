package com.yeditepe.clubs.controller;

import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.dto.request.SubmitApplicationRequest;
import com.yeditepe.clubs.dto.response.ApplicationResponse;
import com.yeditepe.clubs.dto.response.BaseResponse;
import com.yeditepe.clubs.security.CurrentUser;
import com.yeditepe.clubs.security.RequireRole;
import com.yeditepe.clubs.service.ApplicationService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Kulübün uygulama içi kaydolma formu başvuruları. */
@RestController
@RequestMapping("/api/clubs/{clubId}/applications")
public class ApplicationController {
    private final ApplicationService applications;

    public ApplicationController(ApplicationService applications) {
        this.applications = applications;
    }

    @RequireRole(UserRole.STUDENT)
    @PostMapping
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void submit(@CurrentUser User student, @PathVariable String clubId, @Valid @RequestBody SubmitApplicationRequest request) {
        applications.submit(student, clubId, request);
    }

    /** Öğrencinin kendi başvurusu; başvurmadıysa 404. */
    @RequireRole(UserRole.STUDENT)
    @GetMapping("/me")
    ApplicationResponse mine(@CurrentUser User student, @PathVariable String clubId) {
        return ApplicationResponse.from(applications.mine(student, clubId));
    }

    @RequireRole(UserRole.CLUB)
    @DeleteMapping("/{applicationId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void delete(@CurrentUser User actor, @PathVariable String clubId, @PathVariable String applicationId) {
        applications.delete(actor, clubId, applicationId);
    }

    @RequireRole(UserRole.CLUB)
    @GetMapping
    List<ApplicationResponse> list(@CurrentUser User actor, @PathVariable String clubId) {
        return BaseResponse.mapAll(applications.list(actor, clubId), ApplicationResponse::from);
    }
}
