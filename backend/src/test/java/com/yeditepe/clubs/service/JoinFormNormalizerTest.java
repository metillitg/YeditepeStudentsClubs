package com.yeditepe.clubs.service;

import com.yeditepe.clubs.domain.JoinForm;
import com.yeditepe.clubs.domain.JoinFormMode;
import com.yeditepe.clubs.dto.request.JoinFormFieldRequest;
import com.yeditepe.clubs.dto.request.JoinFormRequest;
import com.yeditepe.clubs.exception.ApiException;
import org.junit.jupiter.api.Test;

import java.util.Collections;
import java.util.List;
import java.util.stream.IntStream;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;

class JoinFormNormalizerTest {
    private final JoinFormNormalizer normalizer = new JoinFormNormalizer();

    private static JoinFormRequest link(String url) { return new JoinFormRequest(JoinFormMode.LINK, url, null); }

    private static JoinFormRequest builtIn(List<JoinFormFieldRequest> fields) {
        return new JoinFormRequest(JoinFormMode.BUILT_IN, "", fields);
    }

    @Test
    void nullOrNoneBecomesNone() {
        assertEquals(JoinForm.none(), normalizer.normalize(null));
        assertEquals(JoinForm.none(), normalizer.normalize(new JoinFormRequest(JoinFormMode.NONE, "https://x.example", null)));
    }

    @Test
    void linkRejectsDangerousSchemes() {
        assertThrows(ApiException.class, () -> normalizer.normalize(link("javascript:alert(1)")));
        assertThrows(ApiException.class, () -> normalizer.normalize(link("file:///etc/passwd")));
        assertThrows(ApiException.class, () -> normalizer.normalize(link("")));
        assertThrows(ApiException.class, () -> normalizer.normalize(link("https://")));
    }

    @Test
    void linkAcceptsHttpsAndTrims() {
        JoinForm f = normalizer.normalize(link("  https://forms.gle/x  "));
        assertEquals(JoinFormMode.LINK, f.mode());
        assertEquals("https://forms.gle/x", f.linkUrl());
        assertEquals(List.of(), f.fields());
    }

    @Test
    void builtInWithoutQuestionsIsAllowed() {
        for (JoinFormRequest in : List.of(builtIn(List.of()), builtIn(null),
                builtIn(List.of(new JoinFormFieldRequest("1", "   ", true))))) {
            JoinForm f = normalizer.normalize(in);
            assertEquals(JoinFormMode.BUILT_IN, f.mode());
            assertEquals(List.of(), f.fields());
        }
    }

    @Test
    void builtInDropsBlankQuestionsAndAssignsMissingIds() {
        JoinForm f = normalizer.normalize(builtIn(List.of(
                new JoinFormFieldRequest(null, " Neden? ", true),
                new JoinFormFieldRequest("", "  ", true),
                new JoinFormFieldRequest("keep-me", "Deneyim", false))));
        assertEquals(2, f.fields().size());
        assertEquals("Neden?", f.fields().get(0).label());
        assertFalse(f.fields().get(0).id().isBlank());
        assertEquals("keep-me", f.fields().get(1).id());
        assertFalse(f.fields().get(1).required());
        assertEquals("", f.linkUrl());
    }

    @Test
    void builtInLimitsQuestionCount() {
        List<JoinFormFieldRequest> tooMany = IntStream.rangeClosed(1, JoinFormNormalizer.MAX_FIELDS + 1)
                .mapToObj(i -> new JoinFormFieldRequest(null, "Soru " + i, true)).toList();
        assertThrows(ApiException.class, () -> normalizer.normalize(builtIn(tooMany)));
        assertEquals(0, Collections.emptyList().size());
    }
}
