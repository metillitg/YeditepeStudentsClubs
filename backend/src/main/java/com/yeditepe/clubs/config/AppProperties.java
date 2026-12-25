package com.yeditepe.clubs.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "app")
public record AppProperties(String studentEmailDomain,
                            boolean requireEmailVerification,
                            String tokenSecret,
                            String adminKey) {}
