package com.yeditepe.clubs.dto.response;

import java.util.Map;

/** Etkinlik id'si → "Katılacağım" diyen öğrenci sayısı. Kimlerin katılacağı kulübe verilmez. */
public record GoingCountsResponse(Map<String, Long> counts) implements BaseResponse {}
