package com.yeditepe.clubs.dto;

import com.yeditepe.clubs.dto.response.BaseResponse;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.config.BeanDefinition;
import org.springframework.context.annotation.ClassPathScanningCandidateComponentProvider;
import org.springframework.core.type.filter.RegexPatternTypeFilter;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/** dto.response paketine eklenen her yanıt tipi {@link BaseResponse}'u uygulamalı. */
class ResponseConventionTest {

    @Test
    void everyResponseTypeImplementsBaseResponse() throws Exception {
        var scanner = new ClassPathScanningCandidateComponentProvider(false) {
            @Override protected boolean isCandidateComponent(org.springframework.beans.factory.annotation.AnnotatedBeanDefinition d) { return true; }
        };
        scanner.addIncludeFilter(new RegexPatternTypeFilter(Pattern.compile(".*")));

        List<String> offenders = new ArrayList<>();
        int checked = 0;
        for (BeanDefinition bd : scanner.findCandidateComponents("com.yeditepe.clubs.dto.response")) {
            Class<?> c = Class.forName(bd.getBeanClassName());
            if (c == BaseResponse.class) continue;
            checked++;
            if (!BaseResponse.class.isAssignableFrom(c)) offenders.add(c.getSimpleName());
        }
        assertTrue(checked >= 9, "yanıt tipleri bulunamadı: " + checked);
        assertEquals(List.of(), offenders, "BaseResponse uygulamayan yanıtlar");
    }
}
