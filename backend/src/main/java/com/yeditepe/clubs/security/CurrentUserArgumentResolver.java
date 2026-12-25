package com.yeditepe.clubs.security;

import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.service.UserService;
import org.springframework.core.MethodParameter;
import org.springframework.stereotype.Component;
import org.springframework.web.bind.support.WebDataBinderFactory;
import org.springframework.web.context.request.NativeWebRequest;
import org.springframework.web.method.support.HandlerMethodArgumentResolver;
import org.springframework.web.method.support.ModelAndViewContainer;

/**
 * {@code @CurrentUser User} parametresini doldurur: token'daki kimliğin e-postası doğrulanmış mı,
 * profili var mı kontrol eder; metinde {@link RequireRole} varsa rolü de zorunlu kılar.
 */
@Component
public class CurrentUserArgumentResolver implements HandlerMethodArgumentResolver {
    private final UserService userService;

    public CurrentUserArgumentResolver(UserService userService) {
        this.userService = userService;
    }

    @Override
    public boolean supportsParameter(MethodParameter parameter) {
        return parameter.hasParameterAnnotation(CurrentUser.class) && User.class.equals(parameter.getParameterType());
    }

    @Override
    public Object resolveArgument(MethodParameter parameter, ModelAndViewContainer mavContainer,
                                  NativeWebRequest webRequest, WebDataBinderFactory binderFactory) {
        User user = userService.requireProfile(AuthUserArgumentResolver.require(webRequest));

        RequireRole required = parameter.getMethodAnnotation(RequireRole.class);
        if (required != null && user.role() != required.value()) {
            throw ApiException.forbidden(required.value() == UserRole.STUDENT
                    ? ErrorMessages.STUDENT_ONLY
                    : ErrorMessages.FORBIDDEN);
        }
        return user;
    }
}
