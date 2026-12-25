package com.yeditepe.clubs.config;

import com.yeditepe.clubs.dto.response.ApiResponse;
import com.yeditepe.clubs.dto.response.ErrorResponse;
import org.springframework.core.MethodParameter;
import org.springframework.http.MediaType;
import org.springframework.http.converter.HttpMessageConverter;
import org.springframework.http.server.ServerHttpRequest;
import org.springframework.http.server.ServerHttpResponse;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.servlet.mvc.method.annotation.ResponseBodyAdvice;

/**
 * Controller'ların döndürdüğü her gövdeyi {@code {"data": ...}} zarfına sarar; böylece hiçbir
 * controller zarfı tek tek kurmaz. Yalnızca bu uygulamanın controller paketine uygulanır (Swagger'ın
 * {@code /v3/api-docs} gibi kendi uç noktaları sarılmaz). Hata gövdeleri ({@link ErrorResponse}) ve boş gövdeler (204) sarılmaz.
 */
@RestControllerAdvice(basePackages = "com.yeditepe.clubs.controller")
public class ResponseEnvelopeAdvice implements ResponseBodyAdvice<Object> {

    @Override
    public boolean supports(MethodParameter returnType, Class<? extends HttpMessageConverter<?>> converterType) {
        return true;
    }

    @Override
    public Object beforeBodyWrite(Object body, MethodParameter returnType, MediaType selectedContentType,
                                  Class<? extends HttpMessageConverter<?>> selectedConverterType,
                                  ServerHttpRequest request, ServerHttpResponse response) {
        if (body == null) return body;
        return new ApiResponse<>(body);
    }
}
