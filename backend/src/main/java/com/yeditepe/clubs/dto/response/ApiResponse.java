package com.yeditepe.clubs.dto.response;

/**
 * Başarılı tüm yanıtların zarfı: {@code {"data": ...}}. Controller'lar zarfı kendileri kurmaz;
 * {@link com.yeditepe.clubs.config.ResponseEnvelopeAdvice} tek yerden uygular. Hatalar ise
 * {@link ErrorResponse} ({@code {"error": "..."}}) olarak, zarfsız döner.
 */
public record ApiResponse<T>(T data) implements BaseResponse {}
