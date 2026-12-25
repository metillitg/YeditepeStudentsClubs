package com.yeditepe.clubs.controller;

import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.dto.request.UpdateClubRequest;
import com.yeditepe.clubs.dto.response.BaseResponse;
import com.yeditepe.clubs.dto.response.ClubResponse;
import com.yeditepe.clubs.security.CurrentUser;
import com.yeditepe.clubs.security.RequireRole;
import com.yeditepe.clubs.service.ClubService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/clubs")
public class ClubController {
    private final ClubService clubs;

    public ClubController(ClubService clubs) {
        this.clubs = clubs;
    }

    @GetMapping
    List<ClubResponse> list(@CurrentUser User user) {
        return BaseResponse.mapAll(clubs.list(), ClubResponse::from);
    }

    @RequireRole(UserRole.CLUB)
    @PutMapping("/{clubId}")
    ClubResponse update(@CurrentUser User actor, @PathVariable String clubId, @Valid @RequestBody UpdateClubRequest request) {
        return ClubResponse.from(clubs.update(actor, clubId, request));
    }
}
