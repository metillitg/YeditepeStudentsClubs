package com.yeditepe.clubs.controller;

import io.swagger.v3.oas.annotations.security.SecurityRequirements;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

@RestController
@RequestMapping("/api/health")
@SecurityRequirements
public class HealthController {

    @GetMapping
    Map<String, String> health() {
        return Map.of("status", "ok");
    }
}
