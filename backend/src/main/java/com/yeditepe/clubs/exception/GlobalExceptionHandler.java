package com.yeditepe.clubs.exception;

import com.yeditepe.clubs.dto.response.ErrorResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

/** Tüm hataları iOS istemcisinin beklediği {@code {"error": "..."}} biçiminde döndürür. */
@RestControllerAdvice
public class GlobalExceptionHandler {
    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    @ExceptionHandler(ApiException.class)
    ResponseEntity<ErrorResponse> handleApi(ApiException e) {
        return respond(e.status(), e.getMessage());
    }

    /** Bean Validation (DTO üzerindeki @NotBlank, @Size vb.) ihlalleri: ilk mesaj döner. */
    @ExceptionHandler(MethodArgumentNotValidException.class)
    ResponseEntity<ErrorResponse> handleValidation(MethodArgumentNotValidException e) {
        String message = e.getBindingResult().getFieldErrors().stream()
                .map(f -> f.getDefaultMessage())
                .findFirst()
                .orElse(ErrorMessages.INVALID_REQUEST);
        return respond(HttpStatus.BAD_REQUEST, message);
    }

    @ExceptionHandler(HttpMessageNotReadableException.class)
    ResponseEntity<ErrorResponse> handleUnreadable(HttpMessageNotReadableException e) {
        return respond(HttpStatus.BAD_REQUEST, ErrorMessages.INVALID_BODY);
    }

    @ExceptionHandler(DuplicateKeyException.class)
    ResponseEntity<ErrorResponse> handleDuplicate(DuplicateKeyException e) {
        return respond(HttpStatus.CONFLICT, ErrorMessages.DUPLICATE_RECORD);
    }

    /** Spring MVC'nin kendi hataları (404 yol yok, 405 yöntem, 415 içerik türü...) kendi kodlarıyla, geri kalanı 500 döner. */
    @ExceptionHandler(Exception.class)
    ResponseEntity<ErrorResponse> handleOther(Exception e) {
        if (e instanceof org.springframework.web.ErrorResponse er) {
            return respond(er.getStatusCode(), ErrorMessages.REQUEST_FAILED);
        }
        log.error("Beklenmeyen hata", e);
        return respond(HttpStatus.INTERNAL_SERVER_ERROR, ErrorMessages.SERVER_ERROR);
    }

    private static ResponseEntity<ErrorResponse> respond(HttpStatusCode status, String message) {
        return ResponseEntity.status(status).body(new ErrorResponse(message));
    }
}
