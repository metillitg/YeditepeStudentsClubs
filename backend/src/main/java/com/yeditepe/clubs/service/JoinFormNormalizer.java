package com.yeditepe.clubs.service;

import com.yeditepe.clubs.domain.JoinForm;
import com.yeditepe.clubs.domain.JoinFormField;
import com.yeditepe.clubs.domain.JoinFormMode;
import com.yeditepe.clubs.dto.request.JoinFormFieldRequest;
import com.yeditepe.clubs.dto.request.JoinFormRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.util.Texts;
import org.springframework.stereotype.Component;

import java.net.URI;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

/** Kaydolma formu isteğini doğrular ve normalleştirir. İstemciden gelen hiçbir alana güvenilmez. */
@Component
public class JoinFormNormalizer {
    static final int MAX_FIELDS = 20;
    private static final int MAX_ID_LENGTH = 64;

    public JoinForm normalize(JoinFormRequest in) {
        if (in == null || in.mode() == null) return JoinForm.none();
        return switch (in.mode()) {
            case NONE -> JoinForm.none();
            case LINK -> {
                String url = Texts.strip(in.linkURL());
                requireHttpUrl(url);
                yield new JoinForm(JoinFormMode.LINK, url, List.of());
            }
            case BUILT_IN -> new JoinForm(JoinFormMode.BUILT_IN, "", fields(in.fields()));
        };
    }

    private List<JoinFormField> fields(List<JoinFormFieldRequest> in) {
        List<JoinFormField> out = new ArrayList<>();
        for (JoinFormFieldRequest f : in == null ? List.<JoinFormFieldRequest>of() : in) {
            String label = Texts.strip(f.label());
            if (label.isEmpty()) continue;   // boş sorular sessizce atılır
            String id = Texts.hasText(f.id()) && f.id().length() <= MAX_ID_LENGTH ? f.id() : UUID.randomUUID().toString();
            out.add(new JoinFormField(id, label, f.required()));
        }
        // Soru zorunluluğu yoktur: soru eklenmemiş uygulama içi formda öğrenci yalnızca adı ve numarasıyla başvurur.
        if (out.size() > MAX_FIELDS) {
            throw ApiException.badRequest(ErrorMessages.builtInFormSize(MAX_FIELDS));
        }
        return List.copyOf(out);
    }

    /** {@code javascript:}, {@code file:} gibi şemaları reddeder. */
    static void requireHttpUrl(String url) {
        try {
            URI uri = URI.create(url);
            String scheme = uri.getScheme() == null ? "" : uri.getScheme().toLowerCase();
            if (!(scheme.equals("http") || scheme.equals("https")) || uri.getHost() == null) throw new IllegalArgumentException();
        } catch (IllegalArgumentException e) {
            throw ApiException.badRequest(ErrorMessages.INVALID_FORM_LINK);
        }
    }
}
