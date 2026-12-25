package com.yeditepe.clubs.dto.request;

import jakarta.validation.Valid;

import java.util.List;

public record SubmitApplicationRequest(@Valid List<AnswerRequest> answers) {}
