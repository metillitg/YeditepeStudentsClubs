package com.yeditepe.clubs.controller;

import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.dto.request.GoingRequest;
import com.yeditepe.clubs.dto.response.GoingCountsResponse;
import com.yeditepe.clubs.dto.response.PlanResponse;
import com.yeditepe.clubs.security.CurrentUser;
import com.yeditepe.clubs.security.RequireRole;
import com.yeditepe.clubs.service.PlanService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** Öğrencinin "Katılacağım" planı. */
@RestController
@RequestMapping("/api")
public class PlanController {
    private final PlanService plans;

    public PlanController(PlanService plans) {
        this.plans = plans;
    }

    @RequireRole(UserRole.STUDENT)
    @GetMapping("/me/plan")
    PlanResponse plan(@CurrentUser User student) {
        return new PlanResponse(plans.eventIds(student));
    }

    @RequireRole(UserRole.STUDENT)
    @PutMapping("/events/{eventId}/going")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void setGoing(@CurrentUser User student, @PathVariable String eventId, @RequestBody GoingRequest request) {
        plans.setGoing(student, eventId, request.going());
    }

    /** Kulübün etkinliklerine kaç öğrencinin katılacağı. */
    @RequireRole(UserRole.CLUB)
    @GetMapping("/clubs/{clubId}/going-counts")
    GoingCountsResponse goingCounts(@CurrentUser User actor, @PathVariable String clubId) {
        return new GoingCountsResponse(plans.goingCounts(actor, clubId));
    }
}
