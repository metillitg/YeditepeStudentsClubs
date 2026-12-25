package com.yeditepe.clubs.dto.request;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.Size;

public record JoinFormFieldRequest(
        String id,

        @Size(max = 200, message = "Soru en fazla 200 karakter olabilir.")
        String label,

        @JsonProperty("isRequired") boolean required) {}
