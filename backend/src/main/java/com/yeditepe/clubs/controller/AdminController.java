package com.yeditepe.clubs.controller;

import com.yeditepe.clubs.dto.request.CreateClubAccountRequest;
import com.yeditepe.clubs.dto.response.CreatedClubResponse;
import com.yeditepe.clubs.service.AdminClubService;
import com.yeditepe.clubs.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.security.SecurityRequirements;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/**
 * Yönetici uç noktaları. {@code X-Admin-Key} kontrolü {@code AdminKeyInterceptor}'dadır.
 *
 * <pre>
 * curl -X POST http://localhost:3000/api/admin/clubs -H "X-Admin-Key: $ADMIN_KEY" \
 *      -H "Content-Type: application/json" \
 *      -d '{"email":"bilgisayar@kulup.example","password":"GucluSifre123","name":"Bilgisayar Topluluğu","kind":"club"}'
 * </pre>
 */
@RestController
@RequestMapping("/api/admin")
@SecurityRequirements(@SecurityRequirement(name = OpenApiConfig.ADMIN_KEY))
public class AdminController {
    private final AdminClubService adminClubs;

    public AdminController(AdminClubService adminClubs) {
        this.adminClubs = adminClubs;
    }

    @PostMapping("/clubs")
    @ResponseStatus(HttpStatus.CREATED)
    CreatedClubResponse createClub(@Valid @RequestBody CreateClubAccountRequest request) {
        return adminClubs.createClubAccount(request);
    }
}
