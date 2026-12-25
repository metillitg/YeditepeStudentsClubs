package com.yeditepe.clubs.dto.request;

import com.yeditepe.clubs.domain.JoinFormMode;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Size;

import java.util.List;

public record JoinFormRequest(
        JoinFormMode mode,

        @Size(max = 500, message = "Form bağlantısı en fazla 500 karakter olabilir.")
        String linkURL,

        @Valid List<JoinFormFieldRequest> fields) {}
