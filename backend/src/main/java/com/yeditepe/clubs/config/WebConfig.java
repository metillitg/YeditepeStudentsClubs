package com.yeditepe.clubs.config;

import com.yeditepe.clubs.security.AdminKeyInterceptor;
import com.yeditepe.clubs.security.AuthInterceptor;
import com.yeditepe.clubs.security.AuthUserArgumentResolver;
import com.yeditepe.clubs.security.CurrentUserArgumentResolver;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.method.support.HandlerMethodArgumentResolver;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.util.List;

/** İstek hattı: önce kimlik (Firebase token / yönetici anahtarı), sonra controller parametre çözücüleri. */
@Configuration
public class WebConfig implements WebMvcConfigurer {
    private final AuthInterceptor authInterceptor;
    private final AdminKeyInterceptor adminKeyInterceptor;
    private final AuthUserArgumentResolver authUserResolver;
    private final CurrentUserArgumentResolver currentUserResolver;

    public WebConfig(AuthInterceptor authInterceptor,
                     AdminKeyInterceptor adminKeyInterceptor,
                     AuthUserArgumentResolver authUserResolver,
                     CurrentUserArgumentResolver currentUserResolver) {
        this.authInterceptor = authInterceptor;
        this.adminKeyInterceptor = adminKeyInterceptor;
        this.authUserResolver = authUserResolver;
        this.currentUserResolver = currentUserResolver;
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(authInterceptor)
                .addPathPatterns("/api/**")
                .excludePathPatterns("/api/health", "/api/admin/**");
        registry.addInterceptor(adminKeyInterceptor)
                .addPathPatterns("/api/admin/**");
    }

    @Override
    public void addArgumentResolvers(List<HandlerMethodArgumentResolver> resolvers) {
        resolvers.add(authUserResolver);
        resolvers.add(currentUserResolver);
    }
}
