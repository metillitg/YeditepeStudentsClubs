package com.yeditepe.clubs.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.Clock;

/** Zamana bağlı mantık (QR süreleri, yoklama penceresi) testlerde sabit saatle denenebilsin diye enjekte edilir. */
@Configuration
public class TimeConfig {

    @Bean
    Clock clock() {
        return Clock.systemUTC();
    }
}
