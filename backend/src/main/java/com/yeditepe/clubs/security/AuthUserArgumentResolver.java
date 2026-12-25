package com.yeditepe.clubs.security;

import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import org.springframework.core.MethodParameter;
import org.springframework.stereotype.Component;
import org.springframework.web.bind.support.WebDataBinderFactory;
import org.springframework.web.context.request.NativeWebRequest;
import org.springframework.web.context.request.RequestAttributes;
import org.springframework.web.method.support.HandlerMethodArgumentResolver;
import org.springframework.web.method.support.ModelAndViewContainer;

/** {@link AuthUser} (yalnızca doğrulanmış Firebase kimliği) tipindeki controller parametrelerini doldurur. */
@Component
public class AuthUserArgumentResolver implements HandlerMethodArgumentResolver {

    @Override
    public boolean supportsParameter(MethodParameter parameter) {
        return AuthUser.class.equals(parameter.getParameterType());
    }

    @Override
    public Object resolveArgument(MethodParameter parameter, ModelAndViewContainer mavContainer,
                                  NativeWebRequest webRequest, WebDataBinderFactory binderFactory) {
        return require(webRequest);
    }

    /** İsteğe {@link AuthInterceptor}'ın koyduğu kimlik; yoksa 401. Diğer çözücüler de bunu kullanır. */
    static AuthUser require(NativeWebRequest webRequest) {
        Object attr = webRequest.getAttribute(AuthInterceptor.ATTRIBUTE, RequestAttributes.SCOPE_REQUEST);
        if (attr instanceof AuthUser authUser) return authUser;
        throw ApiException.unauthorized(ErrorMessages.SESSION_REQUIRED);
    }
}
