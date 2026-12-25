package com.yeditepe.clubs.other;

import com.yeditepe.clubs.config.ResponseEnvelopeAdvice;
import com.yeditepe.clubs.controller.HealthController;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;

/** Zarf yalnızca uygulamanın controller paketine uygulanmalı (Swagger'ın /v3/api-docs'u sarılırsa arayüz bozulur). */
class EnvelopeScopeTest {

    /** Başka pakette (springdoc gibi üçüncü taraf bir controller'ı temsil eder). */
    @RestController
    static class ForeignController {
        @GetMapping("/v3/api-docs")
        Map<String, String> docs() { return Map.of("openapi", "3.0.1"); }
    }

    private final MockMvc mvc = MockMvcBuilders
            .standaloneSetup(new HealthController(), new ForeignController())
            .setControllerAdvice(new ResponseEnvelopeAdvice())
            .build();

    @Test
    void ownControllersAreWrapped() throws Exception {
        mvc.perform(get("/api/health")).andExpect(jsonPath("$.data.status").value("ok"));
    }

    @Test
    void foreignControllersAreNotWrapped() throws Exception {
        mvc.perform(get("/v3/api-docs"))
                .andExpect(jsonPath("$.openapi").value("3.0.1"))
                .andExpect(jsonPath("$.data").doesNotExist());
    }
}
