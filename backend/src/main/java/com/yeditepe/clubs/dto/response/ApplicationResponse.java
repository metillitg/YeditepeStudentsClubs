package com.yeditepe.clubs.dto.response;

import com.yeditepe.clubs.domain.Answer;
import com.yeditepe.clubs.domain.ClubApplication;

import java.time.Instant;
import java.util.List;

/** Başvuranın uid'i dışarı verilmez. */
public record ApplicationResponse(String id,
                                  String clubId,
                                  String studentNumber,
                                  String studentName,
                                  List<AnswerResponse> answers,
                                  Instant submittedAt) implements BaseResponse {

    public record AnswerResponse(String fieldId, String label, String value) implements BaseResponse {
        static AnswerResponse from(Answer a) { return new AnswerResponse(a.fieldId(), a.label(), a.value()); }
    }

    public static ApplicationResponse from(ClubApplication a) {
        return new ApplicationResponse(a.id(), a.clubId(), a.studentNumber(), a.studentName(),
                BaseResponse.mapAll(a.answers(), AnswerResponse::from), a.submittedAt());
    }
}
