package com.yeditepe.clubs.config;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.security.SecurityRequirement;
import io.swagger.v3.oas.models.security.SecurityScheme;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Swagger UI ({@code /swagger-ui.html}) ayarları. "Authorize" düğmesine Firebase ID token'ını yapıştırınca
 * korumalı uç noktalar denenebilir. Yönetici uç noktası ayrıca {@code X-Admin-Key} ister.
 * <p>
 * Not: başarılı yanıtlar çalışma anında {@code {"data": ...}} zarfına sarılır
 * ({@link ResponseEnvelopeAdvice}); Swagger şemalarında zarf görünmez, yalnızca iç nesne gösterilir.
 */
@Configuration
public class OpenApiConfig {
    public static final String BEARER = "firebaseIdToken";
    public static final String ADMIN_KEY = "adminKey";

    @Bean
    OpenAPI openApi() {
        return new OpenAPI()
                .info(new Info()
                        .title("Yeditepe Student Clubs API")
                        .version("1.0")
                        .description("Başarılı yanıtlar {\"data\": ...}, hatalar {\"error\": \"...\"} biçimindedir."))
                .components(new Components()
                        .addSecuritySchemes(BEARER, new SecurityScheme()
                                .type(SecurityScheme.Type.HTTP).scheme("bearer").bearerFormat("Firebase ID token"))
                        .addSecuritySchemes(ADMIN_KEY, new SecurityScheme()
                                .type(SecurityScheme.Type.APIKEY).in(SecurityScheme.In.HEADER).name("X-Admin-Key")))
                .addSecurityItem(new SecurityRequirement().addList(BEARER));
    }
}
