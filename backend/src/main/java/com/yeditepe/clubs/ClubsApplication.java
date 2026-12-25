package com.yeditepe.clubs;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

@SpringBootApplication
@ConfigurationPropertiesScan
public class ClubsApplication {
    public static void main(String[] args) {
        SpringApplication.run(ClubsApplication.class, args);
    }
}
