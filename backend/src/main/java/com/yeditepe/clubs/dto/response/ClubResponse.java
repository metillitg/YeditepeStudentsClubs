package com.yeditepe.clubs.dto.response;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.yeditepe.clubs.domain.Club;
import com.yeditepe.clubs.domain.JoinForm;
import com.yeditepe.clubs.domain.JoinFormField;
import com.yeditepe.clubs.domain.JoinFormMode;
import com.yeditepe.clubs.domain.OrganizerKind;

import java.util.List;

/** iOS {@code Club} ile birebir. Kaydolma formu parçaları bu dosyada iç içe tanımlıdır. */
public record ClubResponse(String id,
                           String name,
                           OrganizerKind kind,
                           String category,
                           String tagline,
                           String about,
                           String colorHex,
                           String symbol,
                           String instagram,
                           String contactEmail,
                           JoinFormResponse joinForm) implements BaseResponse {

    public record JoinFormResponse(JoinFormMode mode, String linkURL, List<FieldResponse> fields) implements BaseResponse {
        static JoinFormResponse from(JoinForm f) {
            JoinForm form = f == null ? JoinForm.none() : f;
            List<FieldResponse> fields = form.fields() == null ? List.of() : BaseResponse.mapAll(form.fields(), FieldResponse::from);
            return new JoinFormResponse(form.mode(), BaseResponse.orEmpty(form.linkUrl()), fields);
        }
    }

    public record FieldResponse(String id, String label, @JsonProperty("isRequired") boolean required) implements BaseResponse {
        static FieldResponse from(JoinFormField f) {
            return new FieldResponse(f.id(), f.label(), f.required());
        }
    }

    public static ClubResponse from(Club c) {
        return new ClubResponse(c.id(), c.name(), c.kind(), BaseResponse.orEmpty(c.category()), BaseResponse.orEmpty(c.tagline()),
                BaseResponse.orEmpty(c.about()), c.colorHex(), c.symbol(), BaseResponse.orEmpty(c.instagram()),
                BaseResponse.orEmpty(c.contactEmail()), JoinFormResponse.from(c.joinForm()));
    }
}
