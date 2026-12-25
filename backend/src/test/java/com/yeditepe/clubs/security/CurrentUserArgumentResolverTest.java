package com.yeditepe.clubs.security;

import com.yeditepe.clubs.TestData;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.service.UserService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.core.MethodParameter;
import org.springframework.http.HttpStatus;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.web.context.request.ServletWebRequest;

import java.lang.reflect.Method;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.when;

/** {@code @CurrentUser} + {@code @RequireRole} birlikte: rol kontrolü controller sınırında yapılır. */
@ExtendWith(MockitoExtension.class)
class CurrentUserArgumentResolverTest {
    @Mock UserService users;

    private CurrentUserArgumentResolver resolver;
    private final AuthUser auth = new AuthUser("uid-1", "x@std.yeditepe.edu.tr", true);
    private ServletWebRequest request;

    // Örnek controller metotları
    @SuppressWarnings("unused") void anyRole(@CurrentUser User u) {}
    @SuppressWarnings("unused") @RequireRole(UserRole.STUDENT) void studentOnly(@CurrentUser User u) {}
    @SuppressWarnings("unused") @RequireRole(UserRole.CLUB) void clubOnly(@CurrentUser User u) {}

    @BeforeEach
    void setUp() {
        resolver = new CurrentUserArgumentResolver(users);
        MockHttpServletRequest raw = new MockHttpServletRequest();
        raw.setAttribute(AuthInterceptor.ATTRIBUTE, auth);
        request = new ServletWebRequest(raw);
    }

    private MethodParameter param(String method) throws Exception {
        Method m = CurrentUserArgumentResolverTest.class.getDeclaredMethod(method, User.class);
        return new MethodParameter(m, 0);
    }

    @Test
    void resolvesProfileWhenNoRoleRequired() throws Exception {
        User student = TestData.student();
        when(users.requireProfile(auth)).thenReturn(student);
        assertSame(student, resolver.resolveArgument(param("anyRole"), null, request, null));
    }

    @Test
    void allowsMatchingRole() throws Exception {
        User student = TestData.student();
        when(users.requireProfile(auth)).thenReturn(student);
        assertSame(student, resolver.resolveArgument(param("studentOnly"), null, request, null));
    }

    @Test
    void rejectsWrongRoleWith403() throws Exception {
        when(users.requireProfile(auth)).thenReturn(TestData.student());
        ApiException e = assertThrows(ApiException.class, () -> resolver.resolveArgument(param("clubOnly"), null, request, null));
        assertEquals(HttpStatus.FORBIDDEN, e.status());

        when(users.requireProfile(auth)).thenReturn(TestData.club("c1"));
        e = assertThrows(ApiException.class, () -> resolver.resolveArgument(param("studentOnly"), null, request, null));
        assertEquals(HttpStatus.FORBIDDEN, e.status());
    }

    @Test
    void missingAuthenticationIs401() throws Exception {
        MockHttpServletRequest raw = new MockHttpServletRequest();
        ApiException e = assertThrows(ApiException.class,
                () -> resolver.resolveArgument(param("anyRole"), null, new ServletWebRequest(raw), null));
        assertEquals(HttpStatus.UNAUTHORIZED, e.status());
    }

    @Test
    void supportsOnlyAnnotatedUserParameters() throws Exception {
        assertTrue(resolver.supportsParameter(param("anyRole")));
        Method plain = CurrentUserArgumentResolverTest.class.getDeclaredMethod("plain", User.class);
        assertEquals(false, resolver.supportsParameter(new MethodParameter(plain, 0)));
    }

    @SuppressWarnings("unused") void plain(User u) {}
}
