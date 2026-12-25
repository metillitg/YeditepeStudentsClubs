package com.yeditepe.clubs.dto.response;

import java.util.List;

public record PlanResponse(List<String> eventIds) implements BaseResponse {}
